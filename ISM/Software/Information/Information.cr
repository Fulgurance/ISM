module ISM

    class Software

        class Information
            include ConditionalRequirements

            module Default

                FileLoadProcessSyntaxErrorText1 = "Syntax error while loading "
                FileLoadProcessSyntaxErrorText2 = " at line "
                ArchiveExtensionName = ".tar.xz"
                ArchiveSha512ExtensionName = ".sha512"
                ArchiveSignatureExtensionName = ".sig"
                KernelSourcesSoftwareClassName = "KernelSourcesSoftware"
                TargetClass = /^\s*class\s+Target\s*<\s*(?:::)?ISM::([A-Z]\w*(?:::[A-Z]\w*)*)\s*(?:#.*)?$/

            end

            # Describes one set of selectable options. A nil maximum means unlimited.
            # Example: Python can require at least one interpreter and allow both.
            class OptionGroup

                module Default

                    Unlimited = "unlimited"
                    InvalidGroup = "Invalid option group in %s at line %d. Check its fields, limits and option names."
                    MissingSelection = "%s requires an explicit selection for %s. Choose from %s."
                    InvalidSelection = "%s requires between %d and %s options in the %s group. Selected %d."
                    Header = "    name: "
                    Fallback = "    default:"
                    Minimum = "    minimum: "
                    Maximum = "    maximum: "
                    Members = "    options:"
                    Member = "        "
                    Number = /\A[0-9]+\z/

                end

                def_clone

                getter name : String
                getter defaultOption : String
                getter minimum : Int32
                getter maximum : Int32?
                getter options : Array(String)

                def initialize(@name, @defaultOption, @minimum, @maximum, @options)
                end

                # Read one declaration and reject incomplete or ambiguous definitions.
                # Example: a default must belong to the declared group.
                def self.parse(lines : Array(String), path : String, number : Int32,
                               available : Array(Option), previous : Array(OptionGroup)) : OptionGroup
                    error = ArgumentError.new(Default::InvalidGroup % {path, number})

                    hasDefault = lines[1]?.try(&.starts_with?(Default::Fallback))
                    start = hasDefault ? 2 : 1

                    if lines.size < start + 4 || lines[start + 2] != Default::Members
                        raise error
                    end

                    name = field(lines[0], Default::Header, error)
                    fallback = hasDefault ? field(lines[1], Default::Fallback, error) : String.new
                    minimum = field(lines[start], Default::Minimum, error)
                    maximum = field(lines[start + 1], Default::Maximum, error)
                    members = lines[(start + 3)..].map { |line| field(line, Default::Member, error) }

                    if name.empty? || previous.any? { |group| group.name == name } || members.uniq != members
                        raise error
                    end

                    if !fallback.empty? && !members.includes?(fallback)
                        raise error
                    end

                    members.each do |member|
                        if !available.any? { |option| option.name == member && !option.isPass } ||
                           previous.any? { |group| group.options.includes?(member) }
                            raise error
                        end
                    end

                    lower = minimum.to_i?
                    upper = maximum.to_i?

                    if !Default::Number.matches?(minimum) || !lower || lower > members.size
                        raise error
                    end

                    if maximum != Default::Unlimited
                        if !Default::Number.matches?(maximum) || !upper || upper < 1 || upper < lower || upper > members.size
                            raise error
                        end
                    end

                    return new(name, fallback, lower, upper, members)
                rescue ismFailure
                    ISM::Error.propagate(ismFailure)
                end

                private def self.field(line : String, prefix : String, error : ArgumentError) : String
                    if !line.starts_with?(prefix)
                        raise error
                    end

                    return line.lchop(prefix).strip
                rescue ismFailure
                    ISM::Error.propagate(ismFailure)
                end

                # Preserve the same indentation when saving an installation or settings.
                def lines : Array(String)
                    result = ["#{Default::Header}#{@name}"]

                    unless @defaultOption.empty?
                        result << "#{Default::Fallback} #{@defaultOption}"
                    end
                    result << "#{Default::Minimum}#{@minimum}"
                    result << "#{Default::Maximum}#{maximumText}"
                    result << Default::Members

                    @options.each do |member|
                        result << "#{Default::Member}#{member}"
                    end

                    return result
                rescue ismFailure
                    ISM::Error.propagate(ismFailure)
                end

                def maximumText : String
                    return @maximum.try { |limit| limit.to_s } || Default::Unlimited
                rescue ismFailure
                    ISM::Error.propagate(ismFailure)
                end

                def selection(requested : Set(String), software : Information) : Array(String)
                    selected = @options.select { |member| requested.includes?(member) }

                    unless selected.empty?
                        return selected
                    end
                    unless @defaultOption.empty?
                        return [@defaultOption]
                    end
                    if @minimum == 0
                        return selected
                    end

                    automaticOptions(software).first(@minimum)
                rescue ismFailure
                    ISM::Error.propagate(ismFailure)
                end

                # Rank only a single common dependency whose version constraint varies.
                # Companion requirements must also be satisfiable for this option.
                def automaticOptions(software : Information) : Array(String)
                    branches = @options.map do |name|
                        option = software.options.find { |item| item.name == name }.not_nil!.clone
                        option.active = true
                        option.dependencies(allowDeepSearch: true).group_by(&.fullName)
                    end
                    common = branches.first.keys.select do |key|
                        branches.all? { |branch| branch.has_key?(key) } &&
                            branches.map { |branch| branch[key].map(&.versionDescriptor).sort }.uniq.size > 1
                    end
                    unless common.size == 1
                        return [] of String
                    end

                    shared = software.dependencies(unsorted: true).reject(&.passEnabled).group_by(&.fullName)
                    ranked = [] of Tuple(SemanticVersion, String)

                    branches.each_with_index do |branch, index|
                        version = nil

                        compatible = branch.all? do |key, requirements|
                            available = Ism.getAvailableSoftware(key)
                            candidates = available.versions.reject { |release| Ism.blocked?(release) }

                            if mandatory = shared[key]?
                                requirements = requirements + mandatory
                            end
                            requirements.each do |dependency|
                                candidates = DependencyGraph.matches(AvailableSoftware.new(versions: candidates), dependency.versionDescriptor)
                                candidates = candidates.select { |release| dependency.options.all? { |name| release.optionExist(name) } }
                            end
                            if key == common.first
                                version = candidates.max_of? { |release| SemanticVersion.parse(release.version) }
                            end
                            !candidates.empty?
                        end
                        if compatible && (resolved = version)
                            ranked << {resolved, @options[index]}
                        end
                    end
                    ranked.sort_by!(&.first).reverse!
                    if ranked.size > @minimum && ranked[@minimum - 1][0] == ranked[@minimum][0]
                        return [] of String
                    end
                    ranked.map(&.last)
                rescue ismFailure
                    ISM::Error.propagate(ismFailure)
                end

                def conflict(software : String, selected : Array(String)) : String?
                    if selected.empty? && @minimum > 0 && @defaultOption.empty?
                        return Default::MissingSelection % {software, @name, @options.join(", ")}
                    end
                    if selected.size < @minimum || selected.size > (@maximum || @options.size)
                        return Default::InvalidSelection % {software, @minimum, maximumText, @name, selected.size}
                    end

                    return nil
                rescue ismFailure
                    ISM::Error.propagate(ismFailure)
                end

            end

            class InstalledFile

                module Default

                    CannotOpenInstalledFileForChecksumText = "Cannot open installed file for checksum"
                    InstalledFileChangedTypeWhileRecordingItsChecksumText = "Installed file changed type while recording its checksum: %s"

                end

                def_clone

                getter path : String
                property checksum : String?
                property retiredSoname : String? = nil
                property installationPass : String? = nil
                property generatedConfiguration = false
                property adoptedConfiguration = false
                property distributedChecksum : String? = nil

                # Stores a path and its optional recorded checksum.
                # Example: directories have a path and no content checksum.
                def initialize(@path : String, @checksum : String? = nil)
                end

                # Records the installed entry without following symbolic links.
                # Example: a symlink records the SHA-512 of its link target text.
                def self.capture(path : String, installedPath : String) : InstalledFile?
                    information = File.info?(installedPath, follow_symlinks: false)

                    if !information
                        return nil
                    end

                    checksum = nil

                    if information.symlink?
                        linkTarget = File.readlink(installedPath)
                        checksum = "symlink-sha512:#{Digest::SHA512.hexdigest(linkTarget)}"
                    elsif information.file?
                        checksum = "sha512:#{regularFileChecksum(installedPath: installedPath)}"
                    end

                    return new(path: path, checksum: checksum)
                rescue ismFailure
                    ISM::Error.propagate(ismFailure)
                end

                # Streams the bytes of a regular file into SHA-512.
                # Example: if an entry becomes a symlink or special file, it is not read.
                private def self.regularFileChecksum(installedPath : String) : String
                    flags = LibC::O_RDONLY | LibC::O_NOFOLLOW | LibC::O_NONBLOCK | LibC::O_CLOEXEC
                    descriptor = LibC.open(installedPath, flags)

                    if descriptor < 0
                        raise File::Error.from_os_error(ISM::Software::Information::InstalledFile::Default::CannotOpenInstalledFileForChecksumText, Errno.value, file: installedPath)
                    end

                    input = IO::FileDescriptor.new(descriptor)

                    begin
                        if !input.info.file?
                            raise IO::Error.new((ISM::Software::Information::InstalledFile::Default::InstalledFileChangedTypeWhileRecordingItsChecksumText % {installedPath}))
                        end

                        digest = Digest::SHA512.new
                        digest.update(input)
                        return digest.hexfinal
                    ensure
                        input.close
                    end
                rescue ismFailure
                    ISM::Error.propagate(ismFailure)
                end

            end

            def_clone

            property port : String
            property name : String
            property version : String
            property architectures : Array(String)
            property description : String
            property website : String
            property builtExcludedDependencies = Array(String).new
            property installedRecord = false
            property builtAdditionalDependencies = Array(String).new
            property buildEnvironmentDigest = String.new
            getter providedEnvironment = Array(ProvidedEnvironmentVariable).new
            getter providerSelections = Hash(String, String).new
            property providerFingerprint = String.new
            class ConfigurationDefault
                include Core::Data::Exportable
                def_clone

                property file = String.new
                property section = String.new
                property keyword = String.new
                property value : String? = nil
            end

            property configurationDefaults = Array(ConfigurationDefault).new

            class ConfigurationEdit
                include Core::Data::Exportable
                def_clone

                property file = String.new
                property keyword = String.new
                property previous = String.new
                property current = String.new
                property time = String.new
                property section = String.new
                property automatic = false
                property requester = String.new
                property transaction = String.new
                property beforeDigest = String.new
                property afterDigest = String.new
            end

            property configurationHistory = Array(ConfigurationEdit).new

            class ConfigurationChange
                include Core::Data::Exportable
                def_clone

                property file = String.new
                property section = String.new
                property keyword = String.new
                property operation = String.new
                property previous = String.new
                property current = String.new
                property version = String.new
                property time = String.new
                property beforeDigest = String.new
                property afterDigest = String.new
                property reviewedAt = String.new
            end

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
                return "#{"@#{@port}".colorize(ISM::Core::Colour::Default::Red)}:#{@name.colorize(ISM::Core::Colour::Default::Green)} /#{@version.colorize(ISM::Core::Colour::Default::SoftwareVersion)}/"
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            def stagingPath
                return "#{ISM::Path::BuiltSoftwaresDirectory}#{@port}/#{@name}/#{@version}/"
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            def mainDirectoryPath : String
                return "#{Ism.settings.rootPath}#{Path::SoftwaresDirectory}#{@port}/#{@name}/#{@version}/"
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
                return Settings.path(root: Ism.settings.rootPath, port: @port, name: @name, version: @version)
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            def installedDirectoryPath : String
                return "#{Ism.settings.rootPath}#{Path::InstalledSoftwaresDirectory}#{@port}/#{@name}/"
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            def installedFilePath : String
                return "#{Ism.settings.rootPath}#{Path::InstalledSoftwaresDirectory}#{@port}/#{@name}/#{@version}/#{Filename::Information}"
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

            def dependencies(allowDeepSearch = false, unsorted = false, includeInstalled = false) : Array(Software::Dependency)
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
                            if option.active || option.isPass
                                dependenciesArray.concat(option.dependencies(allowDeepSearch, includeInstalled))
                            end

                            if !option.active && option.isPass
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

            # Reads saved dependencies for an installed build without scheduling new passes.
            # Example: a disabled optional dependency does not constrain the next transaction.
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

            def archiveSha512Name : String
                return "#{archiveName}#{archiveSha512ExtensionName}"
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            def archiveSignatureName : String
                return "#{archiveName}#{archiveSignatureExtensionName}"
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

            def archiveSha512ExtensionName : String
                return Default::ArchiveSha512ExtensionName
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            def archiveSignatureExtensionName : String
                return Default::ArchiveSignatureExtensionName
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            def sourcesLink : String
                return "#{Ism.mirrorsSettings.sourcesLink}#{archiveName}"
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            def sourcesSha512Link : String
                return "#{Ism.mirrorsSettings.sourcesLink}#{archiveSha512Name}"
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            def sourcesSignatureLink : String
                return "#{Ism.mirrorsSettings.sourcesLink}#{archiveSignatureName}"
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            def sourcesPublicKeyLink : String
                keyring = ISM::Core::Security::Keyring.new(rootPath: Ism.settings.rootPath)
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
                return Software::SecurityMap.loadConfiguration(securityMapFilePath)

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
