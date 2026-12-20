module ISM

    class CommandLine

        @blacklistSelections = Hash(String, Set(String)).new

        property planningSoftware = false
        getter buildVariables = Hash(String, String).new
        @preferences = Hash(String, Software::Settings).new

        # Read each scope once per command, including missing files.
        private def preferences(software : Software::Information, version : String = "") : Software::Settings
            path = Software::Settings.path(root: @settings.rootPath, port: software.port, name: software.name, version: version)
            return @preferences[path] ||= Software::Settings.load(path: path)
        end

        # A release cannot cancel a restriction on the entire software.
        def blocked?(software : Software::Information) : Bool
            return preferences(software).blocked || preferences(software, software.version).blocked
        end

        def disabledForReuse(software : Software::Information, name : String) : Bool
            return false if software.isSystemComponent
            preferences(software, software.version).disabledOptions.includes?(name)
        end

        # Leave the catalogue and installed records intact for searches and removal.
        def permitted(available : AvailableSoftware) : AvailableSoftware
            if !@planningSoftware
                return available
            end

            versions = available.versions.reject { |software| blocked?(software) }
            return available if versions.size == available.versions.size
            return AvailableSoftware.new(port: available.port, name: available.name, versions: versions)
        end

        def verifyAllowed(software : Software::Information)
            if blocked?(software)
                cleanCalculationAnimation
                Core::Notification.error(message: Default::PreferenceText::Blocked % software.fullVersionName, error: nil)
                exitProgram(code: Core::ExitCode::DependencyConflict)
            end
        end

        # Select a sole remaining provider only when a blacklist eliminated an alternative.
        private def selectAllowedProvider(software : Software::Information)
            software.getMissingSelectedDependencies.each do |group|
                choices = software.dependencies(unsorted: true).select { |dependency| group.includes?(dependency.fullName) }
                allowed = choices.reject do |dependency|
                    available = getAvailableSoftware(dependency.fullName)
                    permitted(available).greatestVersion(dependency.versionDescriptor).version.empty? &&
                        !available.greatestVersion(dependency.versionDescriptor).version.empty?
                end

                if choices.size == group.size && choices.size > 1 && allowed.size == 1
                    software.selectedDependencies << allowed.first.fullName
                    (@blacklistSelections[software.fullVersionName] ||= Set(String).new) << allowed.first.fullName
                end
            end
        end

        def localRequirements(software : Software::Information) : Array(String)
            general = preferences(software).additionalDependencies
            release = preferences(software, software.version).additionalDependencies
            return general if release.empty?
            return general | release
        end

        # An exclusion applies to mandatory recipe entries only, never to a pass or a provider choice.
        def excludedRequirements(software : Software::Information) : Array(String)
            general = preferences(software).excludedDependencies
            release = preferences(software, software.version).excludedDependencies
            return general if general.empty? && release.empty?

            return (general | release).select do |name|
                # Installed records omit the excluded edges and retain their names separately.
                declared = software.builtExcludedDependencies.includes?(name) || software.recipeDependencies.any? { |entry| entry.fullName == name }
                declared && !software.dependencyIsUnique(name)
            end.sort
        end

        # Version settings override only the names they explicitly define.
        def buildOverrides(software : Software::Information) : Hash(String, String)
            values = Hash(String, String).new
            {"", software.version}.each do |version|
                preferences(software, version).environment.each do |variable|
                    values[variable.name] = variable.value
                end
            end
            return values
        end

        # Record a stable fingerprint without duplicating user values in the installed database.
        def buildDigest(software : Software::Information, fingerprint : String) : String
            values = buildOverrides(software)
            flags = @settings.buildOptions
            values["CFLAGS"] ||= flags
            values["CXXFLAGS"] ||= flags
            return Digest::SHA512.hexdigest(values.to_a.sort.inspect + fingerprint)
        end

        def buildChanged?(installed : Software::Information) : Bool
            return true if localRequirementsChanged?(installed)
            current = getAvailableSoftware(installed.fullName).versions.find { |item| item.version == installed.version }
            return true if current && (current.resources != installed.resources || current.providedEnvironment != installed.providedEnvironment)
            fingerprint = resolveBuildEnvironment(installed.clone).fingerprint
            if installed.buildEnvironmentDigest.empty?
                return true unless fingerprint.empty?
                return !buildOverrides(installed).empty?
            end

            return buildDigest(installed, fingerprint) != installed.buildEnvironmentDigest
        rescue Core::BuildEnvironment::Conflict
            return true
        end

        def localRequirementsChanged?(installed : Software::Information) : Bool
            return false if installed.passEnabled
            return true if installed.builtAdditionalDependencies != localRequirements(installed).sort
            return installed.builtExcludedDependencies != excludedRequirements(installed)
        end

        def beginBuildEnvironment(software : Software::Information)
            unless software.passEnabled
                software.builtAdditionalDependencies = localRequirements(software).sort
                software.builtExcludedDependencies = excludedRequirements(software)
            end
            @providedBuild = resolveBuildEnvironment(software, pinned: true)
            @buildVariables = buildOverrides(software)
            software.buildEnvironmentDigest = buildDigest(software, @providedBuild.fingerprint)
        end

        # Enumerate both scope levels so closed ports can still be unblocked.
        private def preferenceTargets(blocked : Bool, excluded : Bool = false) : Array(Software::Information)
            targets = Array(Software::Information).new
            root = File.join(@settings.rootPath, Path::SettingsSoftwaresDirectory)
            {"*/*", "*/*/*"}.each do |pattern|
                Dir.glob(File.join(root, pattern, Filename::SoftwareSettings)).each do |path|
                    settings = Software::Settings.load(path: path)
                    matches = excluded ? !settings.excludedDependencies.empty? : !settings.additionalDependencies.empty?
                    if blocked ? settings.blocked : matches
                        parts = path.lchop(root).strip('/').split('/')
                        version = parts.size == 4 ? parts[2] : ""
                        targets << Software::Information.new(port: parts[0], name: parts[1], version: version)
                    end
                end
            end
            return targets
        end

        def showBlacklist
            names = preferenceTargets(blocked: true).map do |software|
                software.version.empty? ? software.fullName : software.fullVersionName
            end.sort

            if names.empty?
                puts Default::PreferenceText::Empty
            end

            names.each do |name|
                puts name.colorize(Core::Colour::Default::Red)
            end
        end

        # Match complete names only. Never broaden a misspelled version into a software-wide rule.
        def preferenceTarget(request : String, removing : Bool = false, additional : Bool = false, excluded : Bool = false)
            targets = Hash(String, Software::Information).new
            @softwares.each do |available|
                available.versions.each do |software|
                    if {software.fullName.downcase, software.name.downcase}.includes?(request.downcase)
                        targets[software.fullName] = Software::Information.new(port: software.port, name: software.name)
                    elsif {software.fullVersionName.downcase, software.versionName.downcase}.includes?(request.downcase)
                        targets[software.fullVersionName] = software
                    end
                end
            end

            if removing
                preferenceTargets(blocked: !additional && !excluded, excluded: excluded).each do |software|
                    entry = software.version.empty? ? software.fullName : software.fullVersionName
                    short = software.version.empty? ? software.name : software.versionName
                    if (additional || excluded) && {software.name.downcase, software.fullName.downcase}.includes?(request.downcase)
                        targets[software.fullName] = Software::Information.new(port: software.port, name: software.name)
                    elsif entry.downcase == request.downcase || short.downcase == request.downcase
                        targets[entry] = software
                    end
                end
            end

            if targets.size != 1
                raise ArgumentError.new(Default::PreferenceText::Missing % request.inspect)
            end

            return targets.values.first
        end

        def savePreferences(software : Software::Information, settings : Software::Settings)
            path = Software::Settings.path(root: @settings.rootPath, port: software.port, name: software.name, version: software.version)
            settings.save(path: path)
            @preferences[path] = settings
            name = software.version.empty? ? software.fullName : software.fullVersionName
            Core::Notification.runningProcess(Default::PreferenceText::Saved % name.colorize(Core::Colour::Default::Green))
        end

        def localPreferences(software : Software::Information)
            return preferences(software, software.version)
        end

        # Show the origin of each effective value. An installer may pass its own flags later.
        def showBuildEnvironment(software : Software::Information)
            software = getAvailableSoftware(software.fullName).greatestVersion if software.version.empty?
            name = software.fullVersionName
            puts Default::PreferenceText::Environment % name.colorize(Core::Colour::Default::Green)
            values = buildOverrides(software)
            flags = @settings.buildOptions
            values["CFLAGS"] ||= flags
            values["CXXFLAGS"] ||= flags
            preview = software.clone
            requested = preview.toSoftwareDependency.options.to_set
            preview.optionGroups.each do |group|
                group.selection(requested, preview).each { |option| preview.enableOption(option) }
            end
            providers = resolveBuildEnvironment(preview)
            providers.entries.each do |entry|
                next if values.has_key?(entry.name)
                scope = entry.scope.empty? ? "" : " [#{entry.scope}]"
                puts "    #{entry.name}=#{entry.path.inspect.colorize(Core::Colour::Default::Green)} (#{entry.operation}, #{entry.provider})#{scope}"
            end
            values.keys.sort.each do |key|
                origin = Default::PreferenceText::Target
                if preferences(software).environment.any? { |entry| entry.name == key }
                    origin = Default::PreferenceText::General
                end

                if !software.version.empty? && localPreferences(software).environment.any? { |entry| entry.name == key }
                    origin = Default::PreferenceText::Release
                end

                puts "    #{key}=#{values[key].inspect.colorize(Core::Colour::Default::Green)} (#{origin})"
            end
        end

    end

end
