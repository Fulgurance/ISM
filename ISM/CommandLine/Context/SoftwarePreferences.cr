module ISM

    module CommandLine::Context

        @blacklistSelections = Hash(String, Set(String)).new

        property planningSoftware = false
        getter buildVariables = Hash(String, String).new
        @preferences = Hash(String, Software::Settings).new

        # Read each scope once per command, including missing files.
        private def preferences(software : Software::Information, version : String = "") : Software::Settings
            path = Software::Settings.path(root: @hostSettings.targetPath, port: software.port, name: software.name, version: version)
            return @preferences[path] ||= Software::Settings.load(path: path)
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        # A release cannot cancel a restriction on the entire software.
        def blocked?(software : Software::Information) : Bool
            return preferences(software).blocked || preferences(software, software.version).blocked
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        def disabledForReuse(software : Software::Information, name : String) : Bool
            preferences(software, software.version).disabledOptions.includes?(name)
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        # Leave the catalogue and installed records intact for searches and removal.
        def permitted(available : AvailableSoftware) : AvailableSoftware
            if !@planningSoftware
                return available
            end

            versions = available.versions.reject { |software| blocked?(software) }

            if versions.size == available.versions.size
                return available
            end
            return AvailableSoftware.new(port: available.port, name: available.name, versions: versions)
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        def verifyAllowed(software : Software::Information)
            if blocked?(software)
                cleanCalculationAnimation
                Core::Notification.error(message: Default::PreferenceText::Blocked % software.fullVersionName, error: nil)
                exitProgram(code: Core::ExitCode::DependencyConflict)
            end
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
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
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        def localRequirements(software : Software::Information) : Array(String)
            general = preferences(software).additionalDependencies
            release = preferences(software, software.version).additionalDependencies

            if release.empty?
                return general
            end
            return general | release
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        # An exclusion applies to mandatory recipe entries only, never to a pass or a provider choice.
        def excludedRequirements(software : Software::Information) : Array(String)
            general = preferences(software).excludedDependencies
            release = preferences(software, software.version).excludedDependencies

            if general.empty? && release.empty?
                return general
            end

            return (general | release).select do |name|
                # Installed records omit the excluded edges and retain their names separately.
                declared = software.builtExcludedDependencies.includes?(name) || software.recipeDependencies.any? { |entry| entry.fullName == name }
                declared && !software.dependencyIsUnique(name)
            end.sort
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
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
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        # Record a stable fingerprint without duplicating user values in the installed database.
        def buildDigest(software : Software::Information, fingerprint : String, base : Hash(String, String)? = nil) : String
            values = base ? base.merge(buildOverrides(software: software)) : effectiveEnvironment(software: software)

            return Digest::SHA512.hexdigest(values.to_a.sort.inspect + fingerprint)
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        def buildChanged?(installed : Software::Information) : Bool
            if localRequirementsChanged?(installed)
                return true
            end

            current = getAvailableSoftware(installed.fullName).versions.find { |item| item.version == installed.version }

            if current && (Software::BuildRequirements.changedResources(current: current, installed: installed) || current.providedEnvironment != installed.providedEnvironment)
                return true
            end

            # Compare local settings against the environment recorded at publication.
            fingerprint = installed.providerFingerprint

            if installed.buildEnvironmentDigest.empty?
                unless fingerprint.empty?
                    return true
                end
                return !buildOverrides(installed).empty?
            end

            return buildDigest(software: installed, fingerprint: fingerprint) != installed.buildEnvironmentDigest
        rescue Core::BuildEnvironment::Conflict
            return true
        end

        def localRequirementsChanged?(installed : Software::Information) : Bool
            if installed.passEnabled
                return false
            end
            if installed.builtAdditionalDependencies != localRequirements(installed).sort
                return true
            end
            return installed.builtExcludedDependencies != excludedRequirements(installed)
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        def beginBuildEnvironment(software : Software::Information)
            unless software.passEnabled
                software.builtAdditionalDependencies = localRequirements(software).sort
                software.builtExcludedDependencies = excludedRequirements(software)
            end

            @providedBuild = resolveBuildEnvironment(software, pinned: true)
            @buildVariables = effectiveEnvironment(software)
            software.buildEnvironmentDigest = Digest::SHA512.hexdigest(@buildVariables.to_a.sort.inspect + @providedBuild.fingerprint)
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        # Enumerate both scope levels so closed ports can still be unblocked.
        private def preferenceTargets(blocked : Bool, excluded : Bool = false) : Array(Software::Information)
            targets = Array(Software::Information).new
            root = File.join(@hostSettings.targetPath, Path::SettingsSoftwaresDirectory)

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
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        def showBlacklist
            entries = preferenceTargets(blocked: true).sort_by(&.fullVersionName)

            widths = Core::Display.widths(*Core::Interface::Default::BlockColumns)
            paint = {Core::Colour::Default::White, Core::Colour::Default::White}
            Core::Display.heading(text: Core::Interface::Default::BlockList)
            if entries.empty?
                Core::Interface.paragraph(text: Default::PreferenceText::Empty)
                return
            end

            Core::Display.row(widths: widths, values: {Core::Interface::Default::Software, Core::Interface::Default::Scope}, colours: paint)

            entries.each do |software|
                scope = software.version.presence || Core::Interface::Default::AllVersions
                Core::Display.row(widths: widths, values: {software.fullName, scope}, colours: {Core::Colour::Default::Green, Core::Colour::Default::SoftRed})
            end

            puts
            Core::Interface.field(label: Core::Interface::Default::Rules, value: entries.size, colour: Core::Colour::Default::Amber)
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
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
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        def savePreferences(software : Software::Information, settings : Software::Settings)
            path = Software::Settings.path(root: @hostSettings.targetPath, port: software.port, name: software.name, version: software.version)
            settings.save(path: path)
            @preferences[path] = settings
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        def localPreferences(software : Software::Information)
            return preferences(software, software.version)
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        # Show the origin of each effective value. An installer may pass its own flags later.
        def showBuildEnvironment(software : Software::Information)
            if software.version.empty?
                software = getAvailableSoftware(software.fullName).greatestVersion
            end

            Core::Display.heading(text: Core::Interface::Default::Build)
            Core::Notification::CatalogueDisplay.title(software: software)
            puts
            widths = Core::Display.widths(*Core::Interface::Default::BuildColumns)
            colours = {Core::Colour::Default::White, Core::Colour::Default::Green, Core::Colour::Default::Purple}
            Core::Display.row(widths: widths, values: {Core::Interface::Default::Variable, Core::Interface::Default::Value, Core::Interface::Default::Origin}, colours: colours)
            puts
            values = effectiveEnvironment(software)
            preview = software.clone
            requested = preview.toSoftwareDependency.options.to_set

            preview.optionGroups.each do |group|
                group.selection(requested, preview).each { |option| preview.enableOption(option) }
            end

            providers = resolveBuildEnvironment(preview)

            providers.entries.each do |entry|
                if values.has_key?(entry.name)
                    next
                end

                scope = entry.scope.empty? ? "" : " [#{entry.scope}]"
                Core::Display.row(widths: widths, values: {entry.name, entry.path, "#{entry.operation}, #{entry.provider}#{scope}"}, colours: colours)
            end
            values.keys.sort.each do |key|
                origin = @registry.environmentOwner(key) || Default::PreferenceText::Target

                if preferences(software).environment.any? { |entry| entry.name == key }
                    origin = Default::PreferenceText::General
                end

                if !software.version.empty? && localPreferences(software).environment.any? { |entry| entry.name == key }
                    origin = Default::PreferenceText::Release
                end

                Core::Display.row(widths: widths, values: {key, values[key], origin}, colours: colours)
            end
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

    end
end
