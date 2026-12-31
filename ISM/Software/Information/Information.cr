module ISM

    class Software

        class Information

            include ConditionalRequirements

            def_clone

            property port : String
            property name : String
            property version : String
            property architectures : Array(String)
            property description : String
            property website : String
            property builtExcludedDependencies = Array(String).new
            property appliedMap : String? = nil
            @[ISM::Core::Data::Ignore]
            property protectionHistory = String.new
            @[ISM::Core::Data::Ignore]
            property compilationGrants = String.new
            @[ISM::Core::Data::Ignore]
            property installationGeneration = String.new
            @[ISM::Core::Data::Ignore]
            property authenticatedMap = String.new
            property installedRecord = false
            property builtAdditionalDependencies = Array(String).new
            property buildEnvironmentDigest = String.new
            getter providedEnvironment = Array(ProvidedEnvironmentVariable).new
            @[ISM::Core::Data::Ignore]
            getter platformRequirements = Set(String).new
            @[ISM::Core::Data::Ignore]
            getter bootstrapReleases = Hash(String, String).new

            getter providerSelections = Hash(String, String).new
            property providerFingerprint = String.new

            property configurationDefaults = Array(ConfigurationDefault).new

            property configurationHistory = Array(ConfigurationEdit).new

            property configurationChanges = Array(ConfigurationChange).new
            property appliedPatches = Array(PatchInformation::Applied).new
            getter installedFiles : Array(InstalledFile)

            @[ISM::Core::Data::Ignore]
            @kernelFiles : Tuple(Bool, Bool)?

            def installedFiles=(files : Array(InstalledFile))
                @installedFiles = files
                @kernelFiles = nil
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            # Cache the two facts during parsing. A replaced file list is indexed on first use.
            def indexKernelFiles(&)
                if @installedFiles.empty?
                    return @kernelFiles = {false, false}
                end

                makefile = File.join(KernelHeaders.sourceDirectory(self), KernelHeaders::Default::Makefile)
                candidate = owner = false

                @installedFiles.each do |file|
                    if file.path == makefile
                        candidate = true
                    end
                    if file.path == KernelHeaders::Default::VersionHeader
                        owner = true
                    end
                    yield file
                end

                @kernelFiles = {candidate, owner}
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            def kernelSourcesCandidate : Bool
                (@kernelFiles || indexKernelFiles { })[0]
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            def ownsKernelHeaders : Bool
                (@kernelFiles || indexKernelFiles { })[1]
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            setter dependencies : Array(Software::Dependency)
            setter kernelDependencies : Array(String)
            property options : Array(Software::Option)
            property uniqueDependencies : Array(Array(String))
            property optionGroups : Array(OptionGroup)
            property selectedDependencies : Array(String)
            property allowCodependencies : Array(String)

            def initialize( @port = String.new,
                            @name = String.new,
                            @version = String.new,
                            @architectures = Array(String).new,
                            @description = String.new,
                            @website = String.new,
                            @installedFiles = Array(InstalledFile).new,
                            @dependencies = Array(Software::Dependency).new,
                            @kernelDependencies = Array(String).new,
                            @options = Array(Software::Option).new,
                            @uniqueDependencies = Array(Array(String)).new,
                            @optionGroups = Array(OptionGroup).new,
                            @selectedDependencies = Array(String).new,
                            @allowCodependencies = Array(String).new)
            end

            # Returns installed paths for ownership and removal checks.
            # Example: changing a checksum does not change which package owns a path.
            def installedFilePaths : Array(String)
                return @installedFiles.map { |file| file.path }
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            def self.loadConfiguration(path : String)
                return Parser.fromInformationFile(path)
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            def writeConfiguration(path : String)
                finalPath = path.chomp(path[path.rindex("/")..-1])

                if !Dir.exists?(finalPath)
                    Dir.mkdir_p(finalPath)
                end

                toInformationFile(path)

                rescue exception
                        ISM::Error.report(exception,
                                          message: ISM::Error::Default::WriteConfigurationFileFailure % path)
            end

            def isValid : Bool
                return (@port != "" && @name != "" && @version != "") && File.exists?(filePath)

                rescue exception
                        ISM::Error.report(exception)
            end

            @[ISM::Core::Data::Ignore]
            @installerType : String?

            def type : String
                if language = languageClass
                    return language
                end

                cached = @installerType

                if cached
                    return cached
                end

                File.each_line(requireFilePath) do |line|
                    if declaration = Default::TargetClass.match(line)
                        return @installerType = declaration[1]
                    end
                end

                @installerType = String.new
            rescue File::NotFoundError
                declarativeRecipe? ? "VirtualSoftware" : String.new
            end

            def isKernelSources : Bool
                type == Default::KernelSourcesSoftwareClassName
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            def isConfigured : Bool
                path = settingsFilePath

                if !File.exists?(path)
                    return false
                end

                choices = Settings.load(path: path)
                return !choices.enabledOptions.empty? || !choices.disabledOptions.empty? || !choices.selectedDependencies.empty?

                rescue exception
                        ISM::Error.report(exception)
            end

            def getEnabledPass : String
                @options.each do |option|
                    if option.isPass && option.active
                        return option.name
                    end
                end

                return String.new

                rescue exception
                        ISM::Error.report(exception)
            end

            def getEnabledPassNumber : Int32
                stringNumber = getEnabledPass
                return stringNumber == "" ? 0 : stringNumber.gsub("Pass","").to_i

                rescue exception
                        ISM::Error.report(exception)
            end

            # Preliminary and final builds can require different verified patches.
            def patchSelectionKey : String
                {hiddenName, @options.compact_map { |option| 
                    if option.active
                        option.name
                    end
                 }.sort}.inspect
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            def hiddenName : String
                passName = getEnabledPass
                return "@#{@port}:#{versionName}#{passName == "" ? "" : "-#{passName}"}"
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            def fullName : String
                return "@#{@port}:#{@name}"
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            def versionName : String
                return "#{@name}-#{@version}"
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            def fullVersionName : String
                return "#{fullName}-#{@version}"
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            def colouredFullVersionName : String
                return "#{"@#{@port}".colorize(ISM::Core::Colour::Default::PortName)}:#{@name.colorize(ISM::Core::Colour::Default::Green)} /#{@version.colorize(ISM::Core::Colour::Default::SoftwareVersion)}/"
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            def stagingPath
                return "#{ISM::Path::BuiltSoftwaresDirectory}#{@port}/#{@name}/#{@version}/"
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            def mainDirectoryPath : String
                return "#{Ism.hostSettings.targetPath}#{Path::SoftwaresDirectory}#{@port}/#{@name}/#{@version}/"
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            def filePath : String
                return "#{mainDirectoryPath}#{Filename::Information}"
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            def requireFilePath : String
                return "#{mainDirectoryPath}#{Filename::Installer}"
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            def settingsFilePath : String
                return Settings.path(root: Ism.hostSettings.targetPath, port: @port, name: @name, version: @version)
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            def installedDirectoryPath : String
                return "#{Ism.hostSettings.targetPath}#{Path::InstalledSoftwaresDirectory}#{@port}/#{@name}/"
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            def installedFilePath : String
                return "#{Ism.hostSettings.targetPath}#{Path::InstalledSoftwaresDirectory}#{@port}/#{@name}/#{@version}/#{Filename::Information}"
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            def optionExist(optionName : String) : Bool
                @options.each do |option|
                    if optionName == option.name
                        return true
                    end
                end

                return false

                rescue exception
                        ISM::Error.report(exception)
            end

            def option(optionName : String) : Bool
                @options.each do |option|
                    if optionName == option.name
                        return option.active
                    end
                end

                return false

                rescue exception
                        ISM::Error.report(exception)
            end

            # Check a manual change before saving settings. Switching an exclusive
            # group is done by enabling the replacement, for example GTK instead of Qt.
            def optionGroupConflict(optionName : String) : String?
                @optionGroups.each do |group|
                    if group.options.includes?(optionName)
                        selected = group.options.select { |member| option(member) }
                        return group.conflict(fullVersionName, selected)
                    end
                end

                return nil
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            def enableOption(optionName : String)
                @options.each_with_index do |option, index|
                    if optionName == option.name

                        #Disable other passes if we are enabling a pass
                        if option.isPass
                            currentEnabledPass = getEnabledPass

                            if passEnabled && currentEnabledPass != optionName
                                disableOption(currentEnabledPass)
                            end

                        end

                        @options[index].active = true

                        # Switching an exclusive choice replaces its previous selection.
                        @optionGroups.each do |group|
                            if group.maximum == 1 && group.options.includes?(optionName)
                                group.options.each do |member|
                                    if member != optionName
                                        disableOption(member)
                                    end
                                end
                            end
                        end
                    end
                end

                rescue exception
                        ISM::Error.report(exception)
            end

            def disableOption(optionName : String)
                @options.each_with_index do |option, index|
                    if optionName == option.name
                        @options[index].active = false
                    end
                end

                rescue exception
                        ISM::Error.report(exception)
            end

            def passEnabled : Bool
                @options.each do |option|
                    if option.isPass && option.active
                        return true
                    end
                end

                return false

                rescue exception
                        ISM::Error.report(exception)
            end

            # Local requirements are evaluated in the target root. Never export them as port metadata.
            def recipeDependencies : Array(Software::Dependency)
                entries = Ism.registry.expand(effective(@dependencies, false))

                if @resources.has_key?("COLLECTCOMPONENTS") && !@installedRecord
                    entries = entries + Ism.registry.collect
                end
                return entries
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            @localDependencies : Array(Software::Dependency)?

            private def baseDependencies : Array(Software::Dependency)
                declared = recipeDependencies

                if @name.empty? || @port.empty? || passEnabled
                    return declared
                end

                local = @localDependencies ||= Ism.localRequirements(self).map { |entry| Settings.parseAdditionalDependency(entry) }
                # A settings edit cannot change what was linked into an already installed build.
                exclusions = @installedRecord ? @builtExcludedDependencies : Ism.excludedRequirements(self)

                base = exclusions.empty? ? declared : declared.reject { |entry| exclusions.includes?(entry.fullName) }

                if local.empty?
                    return base
                end
                return (base + local).uniq { |entry| {entry.fullName, entry.versionDescriptor, entry.options} }
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            def dependencies(allowDeepSearch = false, unsorted = false, includeInstalled = false, includePasses = true) : Array(Software::Dependency)
                #Now we can sort everything if needed
                if unsorted
                    return baseDependencies
                end

                dependenciesArray = Array(Software::Dependency).new

                #Check if there is any unique dependencies not selected
                missingSelectedDependencies = getMissingSelectedDependencies

                if missingSelectedDependencies.empty?
                    @options.each do |option|

                        if passEnabled
                            if option.active
                                if option.isPass
                                    return option.dependencies(allowDeepSearch, includeInstalled).reject { |entry| dependencyIsUnique(entry.fullName) && !uniqueDependencyIsEnabled(entry.fullName)}
                                else
                                    dependenciesArray.concat(option.dependencies(allowDeepSearch, includeInstalled))
                                end
                            end
                        else
                            if option.active || (includePasses && option.isPass)
                                dependenciesArray.concat(option.dependencies(allowDeepSearch, includeInstalled))
                            end

                            if includePasses && !option.active && option.isPass
                                requiredPassDependency = self.toSoftwareDependency
                                requiredPassDependency.options.push(option.name)
                                dependenciesArray.push(requiredPassDependency)
                            end
                        end

                    end
                else
                    Ism.cleanCalculationAnimation
                    ISM::Core::Notification.calculationDone
                    ISM::Core::Notification.missingSelectedDependencies(fullName, @version, missingSelectedDependencies)
                    Ism.exitProgram(code: ISM::Core::ExitCode::MissingSelectedDependency)
                end

                if allowDeepSearch
                    return (baseDependencies + dependenciesArray).reject { |entry| dependencyIsUnique(entry.fullName) && !uniqueDependencyIsEnabled(entry.fullName)}
                else
                    #REJECT INSTALLED DEPENDENCIES AND UNIQUE DEPENDENCIES NOT SELECTIONED
                    return baseDependencies.reject { |entry| (!includeInstalled && Ism.softwareIsInstalled(entry.information)) || dependencyIsUnique(entry.fullName) && !uniqueDependencyIsEnabled(entry.fullName)} + dependenciesArray.reject { |entry| entry.passEnabled && Ism.systemInformation.crossToolchainFullyBuilt || dependencyIsUnique(entry.fullName) && !uniqueDependencyIsEnabled(entry.fullName)}
                end

                rescue exception
                        ISM::Error.report(exception)
            end

            # Temporary builds have independent inputs. Normal builds include selected features.
            def buildDependencies : Array(Software::Dependency)
                temporary = passEnabled
                result = temporary ? Array(Software::Dependency).new : buildRequirements.dup

                @options.each do |option|
                    if option.active && option.isPass == temporary
                        result.concat(option.buildRequirements)
                    end
                end

                unless installedRecord || passEnabled
                    BuildRequirements.linkers(software: self).values.uniq.each do |driver|
                        provider = BuildRequirements.provider(driver: driver)

                        if provider != fullName && !result.any? { |edge| edge.fullName == provider }
                            result << Parser.parseDependencyDescriptor(descriptor: provider)
                        end
                    end
                end

                result.reject { |entry| dependencyIsUnique(entry.fullName) && !uniqueDependencyIsEnabled(entry.fullName) }
            rescue failure
                ISM::Error.propagate(failure)
            end

            # The installed runtime graph never follows historical compilation tools.
            def installedChoiceDependencies : Array(Software::Dependency)
                result = Array(Software::Dependency).new

                if !passEnabled
                    result.concat(baseDependencies)
                end

                @options.each do |option|
                    if option.active && (!passEnabled || option.isPass)
                        result.concat(option.dependencies(allowDeepSearch: true))
                    end
                end

                return result.reject { |dependency| dependencyIsUnique(dependency.fullName) && !uniqueDependencyIsEnabled(dependency.fullName) }
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            def kernelDependencies : Array(String)
                dependenciesArray = Array(String).new

                @options.each do |option|

                    if option.active
                        dependenciesArray.concat(option.kernelDependencies)
                    end

                end

                return effective(@kernelDependencies, true) + dependenciesArray

                rescue exception
                        ISM::Error.report(exception)
            end

            def archiveName : String
                return "#{archiveBaseName}#{archiveExtensionName}"
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            def archiveBaseName : String
                return versionName
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            def archiveExtensionName : String
                return Default::ArchiveExtensionName
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            def sourcesLink : String
                return "#{Ism.mirrorsSettings.sourcesLink}#{archiveName}"
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            def sourcesPublicKeyLink : String
                keyring = ISM::Core::Security::Keyring.new(targetPath: Ism.hostSettings.targetPath)
                return keyring.acceptedPublicKeyUrl(path: publicKeyFilePath)
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            def toSoftwareDependency : Software::Dependency
                softwareDependency = Software::Dependency.new

                softwareDependency.port = @port
                softwareDependency.name = @name
                softwareDependency.version = @version

                @options.each do |option|
                    if option.active
                        softwareDependency.options << option.name
                    end
                end

                return softwareDependency

                rescue exception
                        ISM::Error.report(exception)
            end

            def == (other : Software::Information) : Bool
                return @name == other.name &&
                    @version == other.version &&
                    @options == other.options
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            def dependencyIsUnique(dependency : String) : Bool
                return @uniqueDependencies.map {|entry| entry.includes?(dependency)}.includes?(true)

                rescue exception
                        ISM::Error.report(exception)
            end

            def getMissingSelectedDependencies : Array(Array(String))
                result = Array(Array(String)).new

                @uniqueDependencies.each do |uniqueGroup|

                    selected = false

                    @selectedDependencies.each do |selection|
                        if uniqueGroup.any? { |item| item.downcase == selection.downcase}
                            selected = true
                        end
                    end

                    if !selected
                        result.push(uniqueGroup)
                    end
                end

                return result

                rescue exception
                        ISM::Error.report(exception)
            end

            def selectUniqueDependency(dependency : String) : Bool
                selected = false

                @uniqueDependencies.each do |uniqueGroup|
                    if !selected
                        if uniqueGroup.any? { |item| item.downcase == dependency.downcase}
                            selected = true
                        end
                    end

                    if selected
                        #REMOVE OTHER SELECTION
                        uniqueGroup.each do |item|
                            if item.downcase != dependency.downcase
                                @selectedDependencies.delete(item)
                            end
                        end

                        #ADD SELECTION IF NOT PRESENT
                        @selectedDependencies = (@selectedDependencies | [dependency])
                        break
                    end
                end

                return selected

                rescue exception
                        ISM::Error.report(exception)
            end

            def uniqueDependencyIsEnabled(dependency : String) : Bool
                return @selectedDependencies.any? { |item| item.downcase == dependency.downcase}

                rescue exception
                        ISM::Error.report(exception)
            end

            def securityMapFilePath : String
                return "#{mainDirectoryPath}#{Filename::SecurityMap}"

                rescue exception
                    ISM::Error.report(exception)
            end

            def securityMap : Software::SecurityMap
                if @authenticatedMap.empty?
                    @appliedMap ||= PatchInformation.readRegular(path: securityMapFilePath)
                    data = @appliedMap.not_nil!
                else
                    data = Integrity.original(digest: @authenticatedMap)
                end

                Software::SecurityMap.fromData(content: data, source: securityMapFilePath)

                rescue exception
                    ISM::Error.report(exception)
            end

            def publicKeyFilePath : String
                return "#{mainDirectoryPath}#{Filename::PublicKey}"

                rescue exception
                    ISM::Error.report(exception)
            end

            def publicKey : Software::PublicKey
                return Software::PublicKey.loadConfiguration(publicKeyFilePath)

                rescue exception
                    ISM::Error.report(exception)
            end

        end
    end
end
