module ISM

    class Software

        class Information

            def toInformationFile(path : String)
                if File.exists?(path)
                    File.delete(path)
                else
                    finalPath = path.chomp(path[path.rindex("/")..-1])

                    if !Dir.exists?(finalPath)
                        Dir.mkdir_p(finalPath)
                    end
                end

                Parser::SectionKeywords.values.each do |section|

                    if lines = @resources[section]?
                        Parser.appendLineToFile(line: section, path: path)
                        lines.each { |line| Parser.appendLineToFile(line: line, path: path) }
                        next
                    end
                    if ResourceSections.includes?(section)
                        next
                    end
                    case section
                    when Parser::SectionKeywords[:name]
                        Parser.appendLineToFile(line: section, path: path)
                        Parser.appendLineToFile(line: "    #{@name}", path: path)
                    when Parser::SectionKeywords[:version]
                        Parser.appendLineToFile(line: section, path: path)
                        Parser.appendLineToFile(line: "    #{@version}", path: path)
                    when Parser::SectionKeywords[:architectures]
                        if @architectures.empty?
                            next
                        end
                        Parser.appendLineToFile(line: section, path: path)

                        @architectures.each do |architecture|
                            Parser.appendLineToFile(line: "    #{architecture}", path: path)
                        end
                    when Parser::SectionKeywords[:description]
                        if @description.empty?
                            next
                        end
                        Parser.appendLineToFile(line: section, path: path)
                        Parser.appendLineToFile(line: "    #{@description}", path: path)
                    when Parser::SectionKeywords[:website]
                        if @website.empty?
                            next
                        end
                        Parser.appendLineToFile(line: section, path: path)
                        Parser.appendLineToFile(line: "    #{@website}", path: path)
                    when Parser::SectionKeywords[:providedEnvironment]
                        if !@providedEnvironment.empty?
                            Parser.appendLineToFile(line: section, path: path)
                            @providedEnvironment.each_with_index do |variable, index|
                                if index > 0
                                    Parser.appendLineToFile(line: "", path: path)
                                end
                                Parser.appendLineToFile(line: "    name: #{variable.name}", path: path)
                                Parser.appendLineToFile(line: "    value: #{variable.value}", path: path)
                                Parser.appendLineToFile(line: "    operation: #{variable.operation}", path: path)
                                Parser.appendLineToFile(line: "    scope: #{variable.scope}", path: path)
                            end
                        end
                    when Parser::SectionKeywords[:builtExcludedDependencies]
                        unless @builtExcludedDependencies.empty?
                            Parser.appendLineToFile(line: section, path: path)
                            @builtExcludedDependencies.each do |entry|
                                Parser.appendLineToFile(line: "    #{entry}", path: path)
                            end
                        end
                    when Parser::SectionKeywords[:builtAdditionalDependencies]
                        unless @builtAdditionalDependencies.empty?
                            Parser.appendLineToFile(line: section, path: path)
                            @builtAdditionalDependencies.each do |entry|
                                Parser.appendLineToFile(line: "    #{entry}", path: path)
                            end
                        end
                    when Parser::SectionKeywords[:buildEnvironmentDigest]
                        if !@buildEnvironmentDigest.empty?
                            Parser.appendLineToFile(line: section, path: path)
                            Parser.appendLineToFile(line: "    #{@buildEnvironmentDigest}", path: path)
                        end
                    when Parser::SectionKeywords[:appliedPatches]
                        if !@appliedPatches.empty?
                            File.open(path, "a") do |output|
                                Core::Data.writeField(io: output, name: section, value: @appliedPatches)
                            end
                        end
                    when Parser::SectionKeywords[:configurationDefaults]
                        if !@configurationDefaults.empty?
                            File.open(path, "a") do |output|
                                Core::Data.writeField(io: output, name: section, value: @configurationDefaults)
                            end
                        end
                    when Parser::SectionKeywords[:configurationHistory]
                        if !@configurationHistory.empty?
                            File.open(path, "a") do |output|
                                Core::Data.writeField(io: output, name: section, value: @configurationHistory)
                            end
                        end
                    when Parser::SectionKeywords[:configurationChanges]
                        if !@configurationChanges.empty?
                            File.open(path, "a") do |output|
                                Core::Data.writeField(io: output, name: section, value: @configurationChanges)
                            end
                        end
                    when Parser::SectionKeywords[:installedFiles]
                        if @installedFiles.empty?
                            next
                        end
                        Parser.appendLineToFile(line: section, path: path)

                        @installedFiles.each_with_index do |file, index|
                            if index > 0
                                Parser.appendLineToFile(line: "", path: path)
                            end
                            Parser.appendLineToFile(line: "    path: #{Core::Data.encodeScalar(file.path)}", path: path)
                            checksum = file.checksum

                            if checksum
                                Parser.appendLineToFile(line: "    checksum: #{Core::Data.encodeScalar(checksum)}", path: path)
                            end

                            if file.generatedConfiguration
                                Parser.appendLineToFile(line: "    generatedConfiguration: true", path: path)
                            end
                            if file.adoptedConfiguration
                                Parser.appendLineToFile(line: "    adoptedConfiguration: true", path: path)
                            end
                            distributedChecksum = file.distributedChecksum

                            if distributedChecksum
                                Parser.appendLineToFile(line: "    distributedChecksum: #{Core::Data.encodeScalar(distributedChecksum)}", path: path)
                            end

                            retiredSoname = file.retiredSoname

                            if retiredSoname
                                Parser.appendLineToFile(line: "    #{Parser::Default::RetiredSonameField}#{Core::Data.encodeScalar(retiredSoname)}", path: path)
                            end

                            installationPass = file.installationPass

                            if installationPass
                                Parser.appendLineToFile(line: "    installationPass: #{Core::Data.encodeScalar(installationPass)}", path: path)
                            end
                        end
                    when Parser::SectionKeywords[:dependencies]
                        requirements = recipeDependencies

                        if requirements.all? { |dependency| @builtExcludedDependencies.includes?(dependency.fullName) }
                            next
                        end
                        Parser.appendLineToFile(line: section, path: path)

                        requirements.each do |dependency|
                            if @builtExcludedDependencies.includes?(dependency.fullName)
                                next
                            end
                            Parser.appendLineToFile(line: "    @#{dependency.port}:#{dependency.name}#{dependency.versionDescriptor}#{dependency.options.empty? ? "" : "(#{dependency.options.join(",")})"}", path: path)
                        end
                    when Parser::SectionKeywords[:kernelDependencies]
                        kernelRequirements = effective(@kernelDependencies, true)

                        if kernelRequirements.empty?
                            next
                        end
                        Parser.appendLineToFile(line: section, path: path)

                        kernelRequirements.each do |kernelDependency|
                            Parser.appendLineToFile(line: "    #{kernelDependency}", path: path)
                        end
                    when Parser::SectionKeywords[:options]
                        if @options.empty?
                            next
                        end
                        Parser.appendLineToFile(line: section, path: path)

                        @options.each do |option|
                            Parser.appendLineToFile(line: "    #{Parser::OptionKeywords[:name]}: #{option.name}", path: path)
                            Parser.appendLineToFile(line: "    #{Parser::OptionKeywords[:description]}: #{option.description}", path: path)
                            # Always save the resolved state, including disabled options.
                            Parser.appendLineToFile(line: "    #{Parser::OptionKeywords[:active]}: #{option.active ? Parser::BoleanKeywords[:true] : Parser::BoleanKeywords[:false]}", path: path)

                            requirements = option.dependencies(includeInstalled: true)

                            unless requirements.empty?
                                Parser.appendLineToFile(line: "    #{Parser::OptionKeywords[:dependencies]}:", path: path)
                            end
                            requirements.each do |dependency|
                                Parser.appendLineToFile(line: "        @#{dependency.port}:#{dependency.name}#{dependency.versionDescriptor}#{dependency.options.empty? ? "" : "(#{dependency.options.join(",")})"}", path: path)
                            end

                            optionKernel = option.kernelDependencies

                            unless optionKernel.empty?
                                Parser.appendLineToFile(line: "    #{Parser::OptionKeywords[:kernelDependencies]}:", path: path)
                            end
                            optionKernel.each do |kernelDependency|
                                Parser.appendLineToFile(line: "        #{kernelDependency}", path: path)
                            end

                            Parser.appendLineToFile(line: "", path: path)
                        end
                    when Parser::SectionKeywords[:uniqueDependencies]
                        if @uniqueDependencies.empty?
                            next
                        end
                        Parser.appendLineToFile(line: section, path: path)

                        @uniqueDependencies.each do |uniqueSet|
                            Parser.appendLineToFile(line: "    #{uniqueSet.join(",")}", path: path)
                        end
                    when Parser::SectionKeywords[:optionGroups]
                        if @optionGroups.empty?
                            next
                        end
                        Parser.appendLineToFile(line: section, path: path)

                        @optionGroups.each do |group|
                            group.lines.each do |line|
                                Parser.appendLineToFile(line: line, path: path)
                            end

                            Parser.appendLineToFile(line: "", path: path)
                        end
                    when Parser::SectionKeywords[:selectedDependencies]
                        if @selectedDependencies.empty?
                            next
                        end
                        Parser.appendLineToFile(line: section, path: path)

                        Parser.appendLineToFile(line: "    #{@selectedDependencies.join(",")}", path: path)
                    when Parser::SectionKeywords[:allowCodependencies]
                        if @allowCodependencies.empty?
                            next
                        end
                        Parser.appendLineToFile(line: section, path: path)

                        @allowCodependencies.each do |codependency|
                            Parser.appendLineToFile(line: "    #{codependency}", path: path)
                        end
                    else
                        raise "Unknown section: #{section}.Aborted !"
                    end
                end
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            module Parser

                module Default

                    UnexpectedRetiredSoname = "Unexpected retired SONAME"
                    RetiredSonameField = "retiredSoname: "
                    UnexpectedDistributedChecksum = "Unexpected distributed configuration checksum"

                    InvalidInitialSectionMessage = "Line %s\nFile: %s\nInvalid section: %s\nThe file must begin with a valid section heading."
                    InvalidNameMessage = "Line %s\nFile: %s\nIllegal character: %s\nThe declared name contains an invalid character."
                    InvalidVersionMessage = "Line %s\nFile: %s\nIllegal character: %s\nThe declared version contains an invalid character."
                    InvalidArchitectureListMessage = "Line %s\nFile: %s\nIllegal character: %s\nThe declared architecture list contains an invalid character or is incorrectly formatted."
                    InvalidDescriptionMessage = "Line %s\nFile: %s\nIllegal character: %s\nThe declared description contains an invalid character."
                    InvalidWebsiteMessage = "Line %s\nFile: %s\nIllegal character: %s\nThe declared website contains an invalid character."
                    InvalidDependencyListMessage = "Line %s\nFile: %s\nIllegal character: %s\nThe declared dependency list contains an invalid character or is incorrectly formatted."
                    InvalidKernelDependencyListMessage = "Line %s\nFile: %s\nIllegal character: %s\nThe declared kernel dependency list contains an invalid character or is incorrectly formatted."
                    InvalidKernelDependencyMessage = "Line %s\nFile: %s\nIllegal character: %s\nThe declared kernel dependency contains an invalid character or is incorrectly formatted."
                    InvalidOptionListMessage = "Line %s\nFile: %s\nIllegal character: %s\nThe declared option list contains an invalid character or is incorrectly formatted."
                    MissingPass = "Missing installationPass for %s in %s"
                    InvalidUniqueDependencyListMessage = "Line %s\nFile: %s\nIllegal character: %s\nThe declared unique dependency list contains an invalid character, references an invalid dependency, or is incorrectly formatted."

                    InvalidSelectedDependencyListMessage = "Line %s\nFile: %s\nIllegal character: %s\nThe declared selected dependency list contains an invalid character, references an unknown dependency, or is incorrectly formatted."
                    InvalidAllowedCodependencyListMessage = "Line %s\nFile: %s\nIllegal character: %s\nThe declared allowed codependency list contains an invalid character or is incorrectly formatted."

                end

                SectionKeywords = { :components => "COMPONENTS", :provides => "PROVIDES",
                                    :configurationFiles => Configuration::Lifecycle::Default::Files, :allowedLocalTools => LocalTools::Default::Section, :localeGenerator => "LOCALEGENERATOR", :stripping => "STRIPPING", :multipleVersions => "MULTIPLEVERSIONS", :collect => "COLLECTCOMPONENTS",
                                    :commit => "PORTCOMMIT",
                                    :name => "NAME",
                                    :version => "VERSION",
                                    :architectures => "ARCHITECTURES",
                                    :description => "DESCRIPTION",
                                    :website => "WEBSITE",
                                    :groups => "GROUPS",
                                    :users => "USERS",
                                    :shells => "SHELLS",
                                    :loginDenialPrograms => "LOGINDENIALPROGRAMS",
                                    :providedEnvironment => "PROVIDEDENVIRONMENT",
                                    :builtExcludedDependencies => "BUILTEXCLUDEDDEPENDENCIES",
                                    :builtAdditionalDependencies => "BUILTADDITIONALDEPENDENCIES",
                                    :buildEnvironmentDigest => "BUILDENVIRONMENTDIGEST",
                                    :appliedPatches => "APPLIEDPATCHES",
                                    :configurationDefaults => "CONFIGURATIONDEFAULTS",
                                    :configurationHistory => "CONFIGURATIONHISTORY",
                                    :configurationChanges => "CONFIGURATIONCHANGES",
                                    :installedFiles => "INSTALLEDFILES",
                                    :dependencies => "DEPENDENCIES",
                                    :kernelDependencies => "KERNELDEPENDENCIES",
                                    :options => "OPTIONS",
                                    :uniqueDependencies => "UNIQUEDEPENDENCIES",
                                    :optionGroups => "OPTIONGROUPS",
                                    :selectedDependencies => "SELECTEDDEPENDENCIES",
                                    :allowCodependencies => "ALLOWCODEPENDENCIES"}

                OptionKeywords = {  :name => "name",
                                    :description => "description",
                                    :active => "active",
                                    :dependencies => "dependencies",
                                    :kernelDependencies => "kernelDependencies"}

                ComparatorGroupFilter = ">=|<=|=|>|<"

                BoleanKeywords = {  :true => "true",
                                    :false => "false"}

                BoleanGroupFilter = "#{BoleanKeywords.values.join("|")}"

                PortFilter = /\A[\w-]+\z/
                NameFilter = /\A[\w-]+\z/
                VersionFilter = /\A[\w.-]+\z/
                ArchitecturesFilter = /\A\w+\z/
                DescriptionFilter = /\A[\s\S]+\z/
                WebsiteFilter = /\A[\s\S]+\z/

                VersionDescriptorFilter = /((#{ComparatorGroupFilter})[\w.\-\+]+(\s\~\s(#{ComparatorGroupFilter})[\w.\-\+]+)?)/
                OptionsFilter = /(\([\w.-]*(,[\w.-]*)*\))?/
                DependencyFilter = /\A@[\w-]+:[\w-]+\z/
                DependencyVersionFilter = /\A@[\w-]+:[\w-]+#{VersionDescriptorFilter}\z/
                DependencyVersionWithOptionsFilter = /\A@[\w-]+:[\w-]+#{VersionDescriptorFilter}#{OptionsFilter}\z/

                KernelDependenciesFilter = KernelConfiguration::Default::Patterns::RecipeKernelRequirement

                OptionFieldKeywords = { :name => "name",
                                        :description => "description",
                                        :active => "active",
                                        :dependencies => "dependencies",
                                        :kernelDependencies => "kernelDependencies"}
                OptionNameFilter = /\A#{OptionFieldKeywords[:name]}:\s+[\w-]/
                OptionDescriptionFilter = /\A#{OptionFieldKeywords[:description]}:\s+[\w-]/
                OptionActiveFilter = /\A#{OptionFieldKeywords[:active]}:\s+(#{BoleanGroupFilter})\z/
                OptionDependenciesFilter = /\A#{OptionFieldKeywords[:dependencies]}:\s*\z/
                OptionKernelDependenciesFilter = /\A#{OptionFieldKeywords[:kernelDependencies]}:\s*\z/

                AllowCodependenciesFilter = DependencyFilter

                def self.fromInformationFile(path : String) : Information
                    path = File.expand_path(path)
                    file = PatchInformation.readRegular(path: path).lines

                    currentSection = String.new

                    installed = File.dirname(File.dirname(File.dirname(File.dirname(path)))) == File.expand_path(File.join(Ism.settings.rootPath, Path::InstalledSoftwaresDirectory)).chomp('/')
                    baseBlock = RequirementBlock.new
                    optionBlock = RequirementBlock.new

                    currentOption = Hash(String, String).new
                    underOptionDependenciesSubSection = false
                    underOptionKernelDependenciesSubSection = false
                    currentOptionDependencies = Array(Dependency).new
                    currentOptionKernelDependencies = Array(String).new

                    folder = File.dirname(path)
                    port = File.basename(File.dirname(File.dirname(folder)))

                    if file.includes?("PORT") || !PortFilter.matches?(port)
                        raise ArgumentError.new("Obsolete PORT or invalid origin in #{path}")
                    end
                    if !installed && file.includes?("PORTCOMMIT")
                        raise ArgumentError.new("Reserved PORTCOMMIT in #{path}")
                    end
                    name = String.new
                    version = String.new
                    architectures = Array(String).new
                    description = String.new
                    website = String.new
                    providedLines = Array(String).new
                    resources = Hash(String, Array(String)).new
                    providedSection = false
                    builtExcludedDependencies = Array(String).new
                    builtAdditionalDependencies = Array(String).new
                    buildEnvironmentDigest = String.new
                    patchLines = Array(String).new
                    defaultLines = Array(String).new
                    historyLines = Array(String).new
                    changeLines = Array(String).new
                    installedFiles = Array(InstalledFile).new
                    dependencies = Array(Dependency).new
                    kernelDependencies = Array(String).new
                    options = Array(Option).new
                    uniqueDependencies = Array(Array(String)).new
                    optionGroups = Array(OptionGroup).new
                    groupLines = Array(String).new
                    groupStart = 0
                    selectedDependencies = Array(String).new
                    allowCodependencies = Array(String).new

                    # A final sentinel also closes a group at the end of the file.
                    file << String.new
                    file.each_with_index do |line, index|
                        if !groupLines.empty? && (line.starts_with?(OptionGroup::Default::Header) ||
                           Parser::SectionKeywords.values.includes?(line) || index == file.size - 1)
                            optionGroups << OptionGroup.parse(groupLines, path, groupStart, options, optionGroups)
                            groupLines.clear
                        end

                        strippedLine = line.strip

                        if Parser::SectionKeywords.values.includes?(line) || index == file.size - 1
                            baseBlock.finish
                            optionBlock.finish
                        end

                        # Close the previous option at the next name, section or end of file.
                        if currentSection == Parser::SectionKeywords[:options] && !currentOption.empty? &&
                           (Parser::OptionNameFilter.matches?(strippedLine) || Parser::SectionKeywords.values.includes?(line) || index == file.size - 1)
                            optionBlock.finish
                            option = parseOption(currentOption, currentOptionDependencies, currentOptionKernelDependencies)
                            option.conditions = optionBlock.conditions
                            options << option
                            optionBlock = RequirementBlock.new
                            currentOption.clear
                            currentOptionDependencies.clear
                            currentOptionKernelDependencies.clear
                        end

                        if !strippedLine.empty?

                            if Parser::SectionKeywords.values.includes?(line)
                                if line == Parser::SectionKeywords[:providedEnvironment]
                                    if providedSection
                                        raise ArgumentError.new(ProvidedEnvironmentVariable::Default::Invalid % path)
                                    end
                                    providedSection = true
                                end
                                if ResourceSections.includes?(line)
                                    if resources.has_key?(line)
                                        raise ArgumentError.new("Repeated #{line} in #{path}")
                                    end
                                    resources[line] = Array(String).new
                                end
                                currentSection = line
                            end

                            #Error if the first line is not a section
                            if currentSection.empty?
                                raise((ISM::Software::Information::Parser::Default::InvalidInitialSectionMessage % {index + 1, path, line}))
                            end

                            #When we are not declaring a section (under a section)
                            if !Parser::SectionKeywords.values.any? { |entry| entry == line}
                                if lines = resources[currentSection]?
                                    lines << line
                                    next
                                end
                                case currentSection
                                when Parser::SectionKeywords[:name]
                                    #It is the line declaration for name
                                    #We ensure the name pass the filter
                                    if name.empty?
                                        if Parser::NameFilter.matches?(strippedLine)
                                            name = strippedLine
                                        else
                                            raise((ISM::Software::Information::Parser::Default::InvalidNameMessage % {index + 1, path, line}))
                                        end
                                    else
                                        #Name already defined
                                        raise("Line #{index+1}\nFile: #{path}\nInvalid line: #{line}\nThe name has already been defined.")
                                    end
                                when Parser::SectionKeywords[:version]
                                    #It is the line declaration for version
                                    #We ensure the version pass the filter
                                    if version.empty?
                                        if Parser::VersionFilter.matches?(strippedLine)
                                            version = strippedLine
                                        else
                                            raise((ISM::Software::Information::Parser::Default::InvalidVersionMessage % {index + 1, path, line}))
                                        end
                                    else
                                        #Version already defined
                                        raise("Line #{index+1}\nFile: #{path}\nInvalid line: #{line}\nThe version has already been defined.")
                                    end
                                when Parser::SectionKeywords[:architectures]
                                    #It is the line declaration for architectures
                                    #We ensure the architectures pass the filter
                                    if Parser::ArchitecturesFilter.matches?(strippedLine)
                                        architectures.push(strippedLine)
                                    else
                                        raise((ISM::Software::Information::Parser::Default::InvalidArchitectureListMessage % {index + 1, path, line}))
                                    end
                                when Parser::SectionKeywords[:description]
                                    #It is the line declaration for description
                                    #We ensure the description pass the filter
                                    if description.empty?
                                        if Parser::DescriptionFilter.matches?(strippedLine)
                                            description = strippedLine
                                        else
                                            raise((ISM::Software::Information::Parser::Default::InvalidDescriptionMessage % {index + 1, path, line}))
                                        end
                                    else
                                        #Description already defined
                                        raise("Line #{index+1}\nFile: #{path}\nInvalid line: #{line}\nThe description has already been defined.")
                                    end
                                when Parser::SectionKeywords[:website]
                                    #It is the line declaration for website
                                    #We ensure the website pass the filter
                                    if website.empty?
                                        if Parser::WebsiteFilter.matches?(strippedLine)
                                            website = strippedLine
                                        else
                                            raise((ISM::Software::Information::Parser::Default::InvalidWebsiteMessage % {index + 1, path, line}))
                                        end
                                    else
                                        #Website already defined
                                        raise("Line #{index+1}\nFile: #{path}\nInvalid line: #{line}\nThe website has already been defined.")
                                    end
                                when Parser::SectionKeywords[:providedEnvironment]
                                    providedLines << line
                                when Parser::SectionKeywords[:builtExcludedDependencies]
                                    builtExcludedDependencies << strippedLine
                                when Parser::SectionKeywords[:builtAdditionalDependencies]
                                    builtAdditionalDependencies << strippedLine
                                when Parser::SectionKeywords[:buildEnvironmentDigest]
                                    buildEnvironmentDigest = strippedLine
                                when Parser::SectionKeywords[:appliedPatches]
                                    patchLines << line
                                when Parser::SectionKeywords[:configurationDefaults]
                                    defaultLines << line
                                when Parser::SectionKeywords[:configurationHistory]
                                    historyLines << line
                                when Parser::SectionKeywords[:configurationChanges]
                                    changeLines << line
                                when Parser::SectionKeywords[:installedFiles]
                                    parseInstalledFile(record: strippedLine, files: installedFiles, path: path, number: index + 1)
                                when Parser::SectionKeywords[:dependencies]
                                    # Saved dependencies are already resolved. Their indentation has no scope.
                                    unless installed
                                        unless baseBlock.accept(line, path, index + 1, 4, false, dependencies.size)
                                            next
                                        end
                                    end
                                    unless (AbstractReference.matches?(strippedLine) || Parser::DependencyVersionWithOptionsFilter.matches?(strippedLine))
                                        raise(Default::InvalidDependencyListMessage % {index + 1, path, line})
                                    end
                                    dependencies << parseDependencyDescriptor(strippedLine)
                                when Parser::SectionKeywords[:kernelDependencies]
                                    unless baseBlock.accept(line, path, index + 1, 4, true, kernelDependencies.size)
                                        next
                                    end
                                    #It is the line declaration for kernelDependencies
                                    #We ensure the kernelDependencies pass the filter
                                    if Parser::KernelDependenciesFilter.matches?(strippedLine)
                                        kernelDependencies.push(strippedLine)
                                    else
                                        raise((ISM::Software::Information::Parser::Default::InvalidKernelDependencyListMessage % {index + 1, path, line}))
                                    end
                                when Parser::SectionKeywords[:options]
                                    if OptionFieldKeywords.values.any? { |key| strippedLine.starts_with?("#{key}:") }
                                        optionBlock.finish
                                        unless line.starts_with?("    #{strippedLine}")
                                            raise ArgumentError.new("#{path}:#{index + 1} Indent option fields by four spaces.")
                                        end
                                    end
                                    if Parser::OptionNameFilter.matches?(strippedLine)
                                        underOptionDependenciesSubSection = false
                                        underOptionKernelDependenciesSubSection = false

                                        currentOption[Parser::OptionFieldKeywords[:name]] = strippedLine.gsub(/\A#{Parser::OptionFieldKeywords[:name]}:\s+/,"")
                                    elsif Parser::OptionDescriptionFilter.matches?(strippedLine)
                                        underOptionDependenciesSubSection = false
                                        underOptionKernelDependenciesSubSection = false

                                        currentOption[Parser::OptionFieldKeywords[:description]] = strippedLine.gsub(/\A#{Parser::OptionFieldKeywords[:description]}:\s+/,"")
                                    elsif Parser::OptionActiveFilter.matches?(strippedLine)
                                        underOptionDependenciesSubSection = false
                                        underOptionKernelDependenciesSubSection = false

                                        currentOption[Parser::OptionFieldKeywords[:active]] = strippedLine.gsub(/\A#{Parser::OptionFieldKeywords[:active]}:\s+/,"")
                                    elsif Parser::OptionDependenciesFilter.matches?(strippedLine)
                                        unless currentOptionDependencies.empty?
                                            raise ArgumentError.new("#{path}:#{index + 1} Repeated option dependencies.")
                                        end
                                        underOptionDependenciesSubSection = true
                                        underOptionKernelDependenciesSubSection = false

                                    elsif Parser::OptionKernelDependenciesFilter.matches?(strippedLine)
                                        unless currentOptionKernelDependencies.empty?
                                            raise ArgumentError.new("#{path}:#{index + 1} Repeated option kernel dependencies.")
                                        end
                                        underOptionDependenciesSubSection = false
                                        underOptionKernelDependenciesSubSection = true

                                    elsif underOptionDependenciesSubSection
                                        unless optionBlock.accept(line, path, index + 1, 8, false, currentOptionDependencies.size)
                                            next
                                        end
                                        if Parser::DependencyVersionFilter.matches?(strippedLine) || (AbstractReference.matches?(strippedLine) || Parser::DependencyVersionWithOptionsFilter.matches?(strippedLine))
                                            currentOptionDependencies.push(parseDependencyDescriptor(strippedLine))
                                        else
                                            raise((ISM::Software::Information::Parser::Default::InvalidDependencyListMessage % {index + 1, path, line}))
                                        end
                                    elsif underOptionKernelDependenciesSubSection
                                        unless optionBlock.accept(line, path, index + 1, 8, true, currentOptionKernelDependencies.size)
                                            next
                                        end
                                        if Parser::KernelDependenciesFilter.matches?(strippedLine)
                                            currentOptionKernelDependencies.push(strippedLine)
                                        else
                                            raise((ISM::Software::Information::Parser::Default::InvalidKernelDependencyMessage % {index + 1, path, line}))
                                        end
                                    else

                                        raise((ISM::Software::Information::Parser::Default::InvalidOptionListMessage % {index + 1, path, line}))
                                    end
                                when Parser::SectionKeywords[:uniqueDependencies]
                                    #Special case: filter generated dynamically to check if we pass a valid dependency
                                    dependenciesFilter = /(#{dependencies.map {|dependency| dependency.fullName}.join("|")})/
                                    filter = /\A#{dependenciesFilter}(,#{dependenciesFilter})*\z/

                                    if filter.matches?(strippedLine)
                                        uniqueDependencies.push(strippedLine.split(","))
                                    else
                                        raise((ISM::Software::Information::Parser::Default::InvalidUniqueDependencyListMessage % {index + 1, path, line}))
                                    end
                                when Parser::SectionKeywords[:optionGroups]
                                    if groupLines.empty?
                                        groupStart = index + 1
                                    end

                                    groupLines << line.rstrip
                                when Parser::SectionKeywords[:selectedDependencies]
                                    #Special case: filter generated dynamically to check if we pass a valid unique dependency
                                    dependenciesFilter = /(#{uniqueDependencies.flatten.uniq.join("|")})/
                                    filter = /\A#{dependenciesFilter}(,#{dependenciesFilter})*\z/

                                    if filter.matches?(strippedLine)
                                        strippedLine.split(",").each do |selectedDependency|
                                            selectedDependencies.push(selectedDependency)
                                        end
                                    else
                                        raise((ISM::Software::Information::Parser::Default::InvalidSelectedDependencyListMessage % {index + 1, path, line}))
                                    end
                                when Parser::SectionKeywords[:allowCodependencies]
                                    if Parser::AllowCodependenciesFilter.matches?(strippedLine)
                                        allowCodependencies.push(strippedLine)
                                    else
                                        raise((ISM::Software::Information::Parser::Default::InvalidAllowedCodependencyListMessage % {index + 1, path, line}))
                                    end
                                else

                                end
                            end

                        end

                    end

                    unless File.basename(folder) == version && File.basename(File.dirname(folder)) == name
                        raise ArgumentError.new("Directory mismatch for #{name}-#{version} in #{path}")
                    end
                    information = Information.new( port,
                                            name,
                                            version,
                                            architectures,
                                            description,
                                            website,
                                            installedFiles,
                                            dependencies,
                                            kernelDependencies,
                                            options,
                                            uniqueDependencies,
                                            optionGroups,
                                            selectedDependencies,
                                            allowCodependencies)

                    information.installedRecord = installed
                    information.conditions = baseBlock.conditions
                    unless resources.empty?
                        information.resources = resources
                        information.validateDeclarations
                    end
                    information.indexKernelFiles do |entry|
                        if entry.installationPass.to_s.strip.empty?
                            raise Core::Data::ParseError.new(Default::MissingPass % {entry.path, path})
                        end
                    end

                    if providedSection
                        if providedLines.empty?
                            raise ArgumentError.new(ProvidedEnvironmentVariable::Default::Invalid % path)
                        end
                        ProvidedEnvironmentVariable.parse(providedLines, information)
                    end
                    information.builtExcludedDependencies = builtExcludedDependencies
                    information.builtAdditionalDependencies = builtAdditionalDependencies
                    information.buildEnvironmentDigest = buildEnvironmentDigest
                    if !patchLines.empty?
                        heading = Parser::SectionKeywords[:appliedPatches]
                        document = Core::Data.parse(content: "#{heading}\n#{patchLines.join("\n")}", source: path)
                        section = document.section(name: heading).not_nil!
                        information.appliedPatches = document.decode(section, Array(PatchInformation::Applied))
                    end
                    if !installed && (!defaultLines.empty? || !historyLines.empty? || !changeLines.empty?)
                        raise ArgumentError.new(Configuration::Default::Invalid)
                    end

                    if !defaultLines.empty?
                        heading = Parser::SectionKeywords[:configurationDefaults]
                        document = Core::Data.parse(content: "#{heading}\n#{defaultLines.join("\n")}", source: path)
                        section = document.section(name: heading).not_nil!
                        information.configurationDefaults = document.decode(section, Array(ConfigurationDefault))
                    end
                    if !historyLines.empty?
                        heading = Parser::SectionKeywords[:configurationHistory]
                        document = Core::Data.parse(content: "#{heading}\n#{historyLines.join("\n")}", source: path)
                        section = document.section(name: heading).not_nil!
                        information.configurationHistory = document.decode(section, Array(ConfigurationEdit))
                    end
                    if !changeLines.empty?
                        heading = Parser::SectionKeywords[:configurationChanges]
                        document = Core::Data.parse(content: "#{heading}\n#{changeLines.join("\n")}", source: path)
                        section = document.section(name: heading).not_nil!
                        information.configurationChanges = document.decode(section, Array(ConfigurationChange))
                    end

                    return information
                rescue ismFailure
                    ISM::Error.propagate(ismFailure)
                end

                # An omitted active field starts disabled, even after an enabled option.
                # For example, Python-3.12 can be selected later by a dependency.
                private def self.parseOption(fields : Hash(String, String), dependencies : Array(Dependency),
                                             kernelDependencies : Array(String)) : Option
                    active = fields[OptionFieldKeywords[:active]]? == BoleanKeywords[:true]

                    return Option.new(name: fields[OptionFieldKeywords[:name]],
                                      description: fields[OptionFieldKeywords[:description]],
                                      active: active,
                                      dependencies: dependencies.dup,
                                      kernelDependencies: kernelDependencies.dup)
                rescue ismFailure
                    ISM::Error.propagate(ismFailure)
                end

                # Reads the path, checksum and installation pass.
                private def self.parseInstalledFile(record : String, files : Array(InstalledFile), path : String, number : Int32)
                    document = Core::Data.new(Array(Core::Data::Line).new, path)

                    if record.starts_with?("path: ")
                        value = document.scalar(Core::Data::Line.new(record.lchop("path: "), number))
                        files << InstalledFile.new(path: value)
                    elsif record.starts_with?("checksum: ")
                        file = files.last?

                        if !file || file.checksum
                            raise Core::Data::ParseError.new(Core::Data::Default::InvalidData % {path, number, "Unexpected installed file checksum"})
                        end
                        file.checksum = document.scalar(Core::Data::Line.new(record.lchop("checksum: "), number))
                    elsif record == "generatedConfiguration: true" || record == "adoptedConfiguration: true"
                        file = files.last? || raise ArgumentError.new(Configuration::Default::Invalid)

                        if file.generatedConfiguration || file.adoptedConfiguration
                            raise ArgumentError.new(Configuration::Default::Invalid)
                        end
                        file.generatedConfiguration = record.starts_with?("generated")
                        file.adoptedConfiguration = !file.generatedConfiguration
                    elsif record.starts_with?("distributedChecksum: ")
                        file = files.last?

                        if !file || file.distributedChecksum
                            raise Core::Data::ParseError.new(Core::Data::Default::InvalidData % {path, number, Default::UnexpectedDistributedChecksum})
                        end

                        file.distributedChecksum = document.scalar(Core::Data::Line.new(record.lchop("distributedChecksum: "), number))
                    elsif record.starts_with?(Default::RetiredSonameField)
                        file = files.last?

                        if !file || file.retiredSoname
                            raise Core::Data::ParseError.new(Core::Data::Default::InvalidData % {path, number, Default::UnexpectedRetiredSoname})
                        end

                        file.retiredSoname = document.scalar(Core::Data::Line.new(record.lchop(Default::RetiredSonameField), number))
                    elsif record.starts_with?("installationPass: ")
                        file = files.last?

                        if !file || file.installationPass
                            raise Core::Data::ParseError.new(Core::Data::Default::InvalidData % {path, number, "Unexpected installation pass"})
                        end

                        file.installationPass = document.scalar(Core::Data::Line.new(record.lchop("installationPass: "), number))
                    else
                        raise Core::Data::ParseError.new(Core::Data::Default::InvalidData % {path, number, "Expected an installed file path"})
                    end
                rescue ismFailure
                    ISM::Error.propagate(ismFailure)
                end

                AbstractReference = /\A(Component|Implementation):([\w-]+)((?:[><=]+[0-9][\w.-]*)?)(?:\(([\w,-]+)\))?\z/
                def self.parseDependencyDescriptor(descriptor : String) : Dependency
                    if match = AbstractReference.match(descriptor)
                        return Dependency.new(":#{match[1]}", match[2], match[3].presence || ">=0.0.0", match[4]?.try(&.split(',')) || [] of String)
                    end
                    port = descriptor[1..-1].partition(':').first
                    name = descriptor.gsub("@#{port}:","").partition(/[>=<]+/).first
                    options = descriptor.partition('(').last.gsub(")","").split(",").reject { |entry| entry.empty? }
                    version = descriptor.gsub("@#{port}:#{name}","").partition('(').first

                    return Dependency.new(port,name,version,options)
                rescue ismFailure
                    ISM::Error.propagate(ismFailure)
                end

                def self.appendLineToFile(line : String, path : String)
                    File.write(path,"#{line}\n", mode: "a")
                rescue ismFailure
                    ISM::Error.propagate(ismFailure)
                end

            end

        end

    end

end
