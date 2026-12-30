module ISM

    class Software

        class Information

            module Parser

                SectionKeywords = { :notices => "NOTICES", :services => "SERVICES", :bootstrap => "BOOTSTRAP", :serviceManager => "SERVICEMANAGER", :catalogues => "CATALOGUES", :components => "COMPONENTS", :provides => "PROVIDES", :capabilities => Storage::Default::Section,
                                    :buildRequirements => BuildRequirements::Default::Section, :additionalSources => Mirror::Default::Section, :buildResources => Integrity::Default::ResourceSection, :configurationFiles => Configuration::Lifecycle::Default::Files, :language => Information::Default::LanguageSection, :arguments => LocalTools::Default::Arguments, :allowedLocalTools => LocalTools::Default::Section, :localeGenerator => "LOCALEGENERATOR", :stripping => "STRIPPING", :collect => "COLLECTCOMPONENTS",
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
                                    :providerFingerprint => "BUILTPROVIDERFINGERPRINT",
                                    :buildEnvironmentDigest => "BUILDENVIRONMENTDIGEST",
                                    :appliedPatches => "APPLIEDPATCHES",
                                    :configurationDefaults => "CONFIGURATIONDEFAULTS",
                                    :configurationHistory => "CONFIGURATIONHISTORY",
                                    :configurationChanges => "CONFIGURATIONCHANGES",
                                    :buildDependencies => "BUILDDEPENDENCIES",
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
                                    :buildDependencies => "buildDependencies",
                                    :dependencies => "dependencies",
                                    :kernelDependencies => "kernelDependencies"}

                ComparatorGroupFilter = ">=|<=|=|>|<"

                BoleanKeywords = {  :true => "true",
                                    :false => "false"}

                BoleanGroupFilter = "#{BoleanKeywords.values.join("|")}"

                PortFilter = /\A[\w-]+\z/
                NameFilter = /\A[\w-]+\z/
                VersionFilter = Versions::Default::Identifier
                ArchitecturesFilter = /\A\w+\z/
                DescriptionFilter = /\A[\s\S]+\z/
                WebsiteFilter = /\A[\s\S]+\z/

                VersionDescriptorFilter = /((#{ComparatorGroupFilter})[\w.\-\+]+(\s\~\s(#{ComparatorGroupFilter})[\w.\-\+]+)?)/
                OptionsFilter = /(\([\w.-]*(,[\w.-]*)*\))?/
                DependencyFilter = /\A@[\w-]+:[\w-]+\z/
                DependencyVersionFilter = /\A@[\w-]+:[\w-]+(?:\[[\w.+-]+\](?:#{VersionDescriptorFilter})?|#{VersionDescriptorFilter})\z/
                DependencyVersionWithOptionsFilter = /\A@[\w-]+:[\w-]+(?:\[[\w.+-]+\](?:#{VersionDescriptorFilter})?|#{VersionDescriptorFilter})?#{OptionsFilter}\z/

                KernelDependenciesFilter = KernelConfiguration::Default::Patterns::RecipeKernelRequirement

                OptionFieldKeywords = { :name => "name",
                                        :description => "description",
                                        :active => "active",
                                        :buildDependencies => "buildDependencies",
                                    :dependencies => "dependencies",
                                        :kernelDependencies => "kernelDependencies"}
                OptionNameFilter = /\A#{OptionFieldKeywords[:name]}:\s+[\w-]/
                OptionDescriptionFilter = /\A#{OptionFieldKeywords[:description]}:\s+[\w-]/
                OptionActiveFilter = /\A#{OptionFieldKeywords[:active]}:\s+(#{BoleanGroupFilter})\z/
                OptionDependenciesFilter = /\A#{OptionFieldKeywords[:dependencies]}:\s*\z/
                OptionKernelDependenciesFilter = /\A#{OptionFieldKeywords[:kernelDependencies]}:\s*\z/

                AllowCodependenciesFilter = DependencyFilter

                def self.fromInformationFile(path : String, versionFamily : String? = nil) : Information
                    path = File.expand_path(path)
                    fromSnapshot(path: path, content: PatchInformation.readRegular(path: path), versionFamily: versionFamily)
                rescue failure
                    ISM::Error.propagate(failure)
                end

                def self.fromSnapshot(path : String, content : String, versionFamily : String? = nil) : Information
                    file = content.lines

                    currentSection = String.new

                    installed = File.dirname(File.dirname(File.dirname(File.dirname(path)))) == File.expand_path(File.join(Ism.hostSettings.targetPath, Path::InstalledSoftwaresDirectory)).chomp('/')
                    baseBlock = RequirementBlock.new
                    optionBlock = RequirementBlock.new

                    currentOption = Hash(String, String).new
                    underBuild = false
                    underOptionDependenciesSubSection = false
                    underOptionKernelDependenciesSubSection = false
                    currentOptionBuildDependencies = Array(Dependency).new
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
                    buildSection = false
                    providerFingerprint = String.new
                    buildEnvironmentDigest = String.new
                    patchLines = Array(String).new
                    defaultLines = Array(String).new
                    historyLines = Array(String).new
                    changeLines = Array(String).new
                    evidence = installed ? Integrity.authenticate(path: path, content: content) : nil
                    installedFiles = evidence.try(&.files) || Array(InstalledFile).new
                    buildDependencies = Array(Dependency).new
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

                        if strippedLine.empty? && currentSection == BuildRequirements::Default::Section
                            rows = resources[currentSection]

                            if !rows.empty? && !rows.last.empty?
                                rows << String.new
                            end
                        end

                        if Parser::SectionKeywords.values.includes?(line) || index == file.size - 1
                            baseBlock.finish
                            optionBlock.finish
                        end

                        # Close the previous option at the next name, section or end of file.
                        if currentSection == Parser::SectionKeywords[:options] && !currentOption.empty? &&
                           (Parser::OptionNameFilter.matches?(strippedLine) || Parser::SectionKeywords.values.includes?(line) || index == file.size - 1)
                            optionBlock.finish
                            option = parseOption(currentOption, currentOptionDependencies, currentOptionKernelDependencies)
                            option.declaredBuildDependencies = currentOptionBuildDependencies.dup
                            currentOptionBuildDependencies.clear
                            option.conditions = optionBlock.conditions
                            options << option
                            optionBlock = RequirementBlock.new
                            currentOption.clear
                            currentOptionDependencies.clear
                            currentOptionKernelDependencies.clear
                        end

                        if !strippedLine.empty?

                            if Parser::SectionKeywords.values.includes?(line)
                                if line == Parser::SectionKeywords[:buildDependencies]
                                    if buildSection
                                        raise ArgumentError.new("Repeated #{line} in #{path}")
                                    end

                                    buildSection = true
                                end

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
                                when Parser::SectionKeywords[:providerFingerprint]
                                    unless installed && providerFingerprint.empty? && Default::ProviderDigest.matches?(strippedLine)
                                        raise ArgumentError.new(Default::InvalidFingerprint % path)
                                    end

                                    providerFingerprint = strippedLine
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
                                when Parser::SectionKeywords[:buildDependencies]
                                    # Saved buildDependencies are already resolved. Their indentation has no scope.
                                    unless installed
                                        unless baseBlock.accept(line: line, path: path, number: index + 1, base: 4, kernel: false, index: -1 - buildDependencies.size)
                                            next
                                        end
                                    end
                                    unless (AbstractReference.matches?(strippedLine) || Parser::DependencyVersionWithOptionsFilter.matches?(strippedLine))
                                        raise(Default::InvalidDependencyListMessage % {index + 1, path, line})
                                    end
                                    buildDependencies << parseDependencyDescriptor(descriptor: strippedLine)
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
                                        underBuild = strippedLine == "#{OptionFieldKeywords[:buildDependencies]}:"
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
                                    elsif strippedLine == "#{OptionFieldKeywords[:buildDependencies]}:"
                                        unless currentOptionBuildDependencies.empty?
                                            raise ArgumentError.new(Default::RepeatedBuild % {path, index + 1})
                                        end

                                        underOptionDependenciesSubSection = false
                                        underOptionKernelDependenciesSubSection = false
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

                                    elsif underBuild
                                        unless optionBlock.accept(line: line, path: path, number: index + 1, base: 8, kernel: false, index: -1 - currentOptionBuildDependencies.size)
                                            next
                                        end
                                        if Parser::DependencyVersionFilter.matches?(strippedLine) || (AbstractReference.matches?(strippedLine) || Parser::DependencyVersionWithOptionsFilter.matches?(strippedLine))
                                            currentOptionBuildDependencies.push(parseDependencyDescriptor(descriptor: strippedLine))
                                        else
                                            raise((ISM::Software::Information::Parser::Default::InvalidDependencyListMessage % {index + 1, path, line}))
                                        end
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

                    if evidence && evidence.installationPass != information.getEnabledPass
                        raise IO::Error.new(Integrity::Default::Invalid % path)
                    end

                    if evidence
                        information.authenticatedMap = evidence.securityMap
                        information.protectionHistory = evidence.protections
                        information.installationGeneration = evidence.generation
                    end

                    information.installedRecord = installed
                    information.declaredBuildDependencies = buildDependencies
                    information.conditions = baseBlock.conditions

                    unless resources.empty?
                        if !installed && resources.has_key?(Information::Default::LanguageSection) &&
                           File.info?(File.join(File.dirname(path), Filename::Installer), follow_symlinks: false)
                            raise ArgumentError.new(Information::Default::InvalidLanguage)
                        end

                        if rows = resources[BuildRequirements::Default::Section]?
                            if rows.last?.try(&.empty?)
                                rows.pop
                            end
                        end

                        information.resources = resources
                        Mirror.selection(software: information)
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
                        ProvidedEnvironmentVariable.parse(lines: providedLines, software: information, versionFamily: versionFamily)
                    end

                    information.builtExcludedDependencies = builtExcludedDependencies
                    information.builtAdditionalDependencies = builtAdditionalDependencies
                    information.providerFingerprint = providerFingerprint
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

                AbstractReference = /\A(Component|Implementation):([\w-]+)((?:[><=]+[0-9][\w.-]*)?)(?:\(([\w,-]+)\))?\z/
                def self.parseDependencyDescriptor(descriptor : String) : Dependency
                    if match = AbstractReference.match(descriptor)
                        return Dependency.new(
                            port: ":#{match[1]}",
                            name: match[2],
                            version: match[3],
                            options: match[4]?.try(&.split(',')) || [] of String)
                    end

                    port = descriptor[1..-1].partition(':').first
                    name = descriptor.lchop("@#{port}:").partition(/[>=<(\[]/).first
                    options = descriptor.partition('(').last.gsub(")","").split(",").reject { |entry| entry.empty? }

                    version = descriptor.gsub("@#{port}:#{name}","").partition('(').first

                    return Dependency.new(port,name,version,options)
                rescue ismFailure
                    ISM::Error.propagate(ismFailure)
                end

            end
        end
    end
end
