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
                    next if ResourceSections.includes?(section)
                    case section
                    when Parser::SectionKeywords[:port]
                        Parser.appendLineToFile(line: section, path: path)
                        Parser.appendLineToFile(line: "    #{@port}", path: path)
                    when Parser::SectionKeywords[:name]
                        Parser.appendLineToFile(line: section, path: path)
                        Parser.appendLineToFile(line: "    #{@name}", path: path)
                    when Parser::SectionKeywords[:version]
                        Parser.appendLineToFile(line: section, path: path)
                        Parser.appendLineToFile(line: "    #{@version}", path: path)
                    when Parser::SectionKeywords[:architectures]
                        next if @architectures.empty?
                        Parser.appendLineToFile(line: section, path: path)

                        @architectures.each do |architecture|
                            Parser.appendLineToFile(line: "    #{architecture}", path: path)
                        end
                    when Parser::SectionKeywords[:description]
                        next if @description.empty?
                        Parser.appendLineToFile(line: section, path: path)
                        Parser.appendLineToFile(line: "    #{@description}", path: path)
                    when Parser::SectionKeywords[:website]
                        next if @website.empty?
                        Parser.appendLineToFile(line: section, path: path)
                        Parser.appendLineToFile(line: "    #{@website}", path: path)
                    when Parser::SectionKeywords[:providedEnvironment]
                        if !@providedEnvironment.empty?
                            Parser.appendLineToFile(line: section, path: path)
                            @providedEnvironment.each_with_index do |variable, index|
                                Parser.appendLineToFile(line: "", path: path) if index > 0
                                Parser.appendLineToFile(line: "    name: #{variable.name}", path: path)
                                Parser.appendLineToFile(line: "    value: #{variable.value}", path: path)
                                Parser.appendLineToFile(line: "    operation: #{variable.operation}", path: path)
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
                    when Parser::SectionKeywords[:installedFiles]
                        next if @installedFiles.empty?
                        Parser.appendLineToFile(line: section, path: path)

                        @installedFiles.each_with_index do |file, index|
                            Parser.appendLineToFile(line: "", path: path) if index > 0
                            Parser.appendLineToFile(line: "    path: #{Core::Data.encodeScalar(file.path)}", path: path)
                            checksum = file.checksum
                            if checksum
                                Parser.appendLineToFile(line: "    checksum: #{Core::Data.encodeScalar(checksum)}", path: path)
                            end

                            Parser.appendLineToFile(line: "    generatedConfiguration: true", path: path) if file.generatedConfiguration
                            Parser.appendLineToFile(line: "    adoptedConfiguration: true", path: path) if file.adoptedConfiguration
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
                        next if @dependencies.all? { |dependency| @builtExcludedDependencies.includes?(dependency.fullName) }
                        Parser.appendLineToFile(line: section, path: path)

                        @dependencies.each do |dependency|
                            next if @builtExcludedDependencies.includes?(dependency.fullName)
                            Parser.appendLineToFile(line: "        @#{dependency.port}:#{dependency.name}#{dependency.versionDescriptor}#{dependency.options.empty? ? "" : "(#{dependency.options.join(",")})"}", path: path)
                        end
                    when Parser::SectionKeywords[:kernelDependencies]
                        next if @kernelDependencies.empty?
                        Parser.appendLineToFile(line: section, path: path)

                        @kernelDependencies.each do |kernelDependency|
                            Parser.appendLineToFile(line: "    #{kernelDependency}", path: path)
                        end
                    when Parser::SectionKeywords[:options]
                        next if @options.empty?
                        Parser.appendLineToFile(line: section, path: path)

                        @options.each do |option|
                            Parser.appendLineToFile(line: "    #{Parser::OptionKeywords[:name]}: #{option.name}", path: path)
                            Parser.appendLineToFile(line: "    #{Parser::OptionKeywords[:description]}: #{option.description}", path: path)
                            # Always save the resolved state, including disabled options.
                            Parser.appendLineToFile(line: "    #{Parser::OptionKeywords[:active]}: #{option.active ? Parser::BoleanKeywords[:true] : Parser::BoleanKeywords[:false]}", path: path)

                            requirements = option.dependencies(includeInstalled: true)
                            Parser.appendLineToFile(line: "    #{Parser::OptionKeywords[:dependencies]}:", path: path) unless requirements.empty?
                            requirements.each do |dependency|
                                Parser.appendLineToFile(line: "        @#{dependency.port}:#{dependency.name}#{dependency.versionDescriptor}#{dependency.options.empty? ? "" : "(#{dependency.options.join(",")})"}", path: path)
                            end

                            Parser.appendLineToFile(line: "    #{Parser::OptionKeywords[:kernelDependencies]}:", path: path) unless option.kernelDependencies.empty?
                            option.kernelDependencies.each do |kernelDependency|
                                Parser.appendLineToFile(line: "        #{kernelDependency}", path: path)
                            end

                            Parser.appendLineToFile(line: "", path: path)
                        end
                    when Parser::SectionKeywords[:uniqueDependencies]
                        next if @uniqueDependencies.empty?
                        Parser.appendLineToFile(line: section, path: path)

                        @uniqueDependencies.each do |uniqueSet|
                            Parser.appendLineToFile(line: "    #{uniqueSet.join(",")}", path: path)
                        end
                    when Parser::SectionKeywords[:optionGroups]
                        next if @optionGroups.empty?
                        Parser.appendLineToFile(line: section, path: path)

                        @optionGroups.each do |group|
                            group.lines.each do |line|
                                Parser.appendLineToFile(line: line, path: path)
                            end

                            Parser.appendLineToFile(line: "", path: path)
                        end
                    when Parser::SectionKeywords[:selectedDependencies]
                        next if @selectedDependencies.empty?
                        Parser.appendLineToFile(line: section, path: path)

                        Parser.appendLineToFile(line: "    #{@selectedDependencies.join(",")}", path: path)
                    when Parser::SectionKeywords[:allowCodependencies]
                        next if @allowCodependencies.empty?
                        Parser.appendLineToFile(line: section, path: path)

                        @allowCodependencies.each do |codependency|
                            Parser.appendLineToFile(line: "    #{codependency}", path: path)
                        end
                    else
                        raise "Unknown section: #{section}.Aborted !"
                    end
                end
            end

            module Parser

                module Default

                    UnexpectedRetiredSoname = "Unexpected retired SONAME"
                    RetiredSonameField = "retiredSoname: "
                    UnexpectedDistributedChecksum = "Unexpected distributed configuration checksum"

                    InvalidInitialSectionMessage = "Line %s\nFile: %s\nInvalid section: %s\nThe file must begin with a valid section heading."
                    InvalidPortMessage = "Line %s\nFile: %s\nIllegal character: %s\nThe declared port contains an invalid character."
                    InvalidNameMessage = "Line %s\nFile: %s\nIllegal character: %s\nThe declared name contains an invalid character."
                    InvalidVersionMessage = "Line %s\nFile: %s\nIllegal character: %s\nThe declared version contains an invalid character."
                    InvalidArchitectureListMessage = "Line %s\nFile: %s\nIllegal character: %s\nThe declared architecture list contains an invalid character or is incorrectly formatted."
                    InvalidDescriptionMessage = "Line %s\nFile: %s\nIllegal character: %s\nThe declared description contains an invalid character."
                    InvalidWebsiteMessage = "Line %s\nFile: %s\nIllegal character: %s\nThe declared website contains an invalid character."
                    UnmatchedConditionalEndMessage = "Line %s\nFile: %s\nUnexpected end: %s\nThere is no matching conditional block."
                    InvalidDependencyListMessage = "Line %s\nFile: %s\nIllegal character: %s\nThe declared dependency list contains an invalid character or is incorrectly formatted."
                    InvalidKernelDependencyListMessage = "Line %s\nFile: %s\nIllegal character: %s\nThe declared kernel dependency list contains an invalid character or is incorrectly formatted."
                    InvalidKernelDependencyMessage = "Line %s\nFile: %s\nIllegal character: %s\nThe declared kernel dependency contains an invalid character or is incorrectly formatted."
                    InvalidOptionListMessage = "Line %s\nFile: %s\nIllegal character: %s\nThe declared option list contains an invalid character or is incorrectly formatted."
                    MissingPass = "Missing installationPass for %s in %s"
                    InvalidUniqueDependencyListMessage = "Line %s\nFile: %s\nIllegal character: %s\nThe declared unique dependency list contains an invalid character, references an invalid dependency, or is incorrectly formatted."

                    InvalidSelectedDependencyListMessage = "Line %s\nFile: %s\nIllegal character: %s\nThe declared selected dependency list contains an invalid character, references an unknown dependency, or is incorrectly formatted."
                    InvalidAllowedCodependencyListMessage = "Line %s\nFile: %s\nIllegal character: %s\nThe declared allowed codependency list contains an invalid character or is incorrectly formatted."
                    AmbiguousComparisonValueMessage = "Ambiguous value: %s\n for comparison: %s"
                    UnknownKeywordForComparisonText = "Unknown keyword: %s\nfor comparison: %s"
                    UnknownComparatorForComparisonText = "Unknown comparator: %s\nfor comparison: %s"

                end

                SectionKeywords = { :port => "PORT",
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

                ConditionKeywords = {   :if => "if",
                                        :elsif => "elsif",
                                        :else => "else",
                                        :end => "end"}

                LogicalKeywords = { :and => "&&",
                                    :or => "||"}

                ComparatorKeywords = {  :equal => "=",
                                        :lessOrEqual => "<=",
                                        :greaterOrEqual => ">=",
                                        :less => "<",
                                        :greater => ">",
                                        :selected => "selected"}

                APIKeywords = { :component => "component",
                                :software => "software"}

                APIKeywordsFilters = {:component => /(#{APIKeywords[:component]}\(\"[\s\S]+\"\))/}

                BoleanKeywords = {  :true => "true",
                                    :false => "false"}

                ComparatorGroupFilter = "#{ComparatorKeywords.values.join("|")}"
                APIKeywordsGroupFilter = "#{APIKeywordsFilters.values.join("|")}"
                BoleanGroupFilter = "#{BoleanKeywords.values.join("|")}"

                ComparisonFilter1 = /#{APIKeywordsGroupFilter}/
                ComparisonFilter2 = /\"[\s\S]+\"/
                ComparisonFilter = /(#{ComparisonFilter1})\s+(#{ComparatorGroupFilter})\s+(#{ComparisonFilter2})/

                AndFilter = /\s+#{LogicalKeywords[:and].split.map {|char| "\\#{char}"}.join}\s+(#{ComparisonFilter})/
                OrFilter = /\s+#{LogicalKeywords[:or].split.map {|char| "\\#{char}"}.join}\s+(#{ComparisonFilter})/

                IfFilter = /\A#{ConditionKeywords[:if]}\s+#{ComparisonFilter}((#{AndFilter})|(#{OrFilter}))*\z/
                ElsifFilter = /\A#{ConditionKeywords[:elsif]}\s+#{ComparisonFilter}((#{AndFilter})|(#{OrFilter}))*\z/
                ElseFilter = /\A\s*#{ConditionKeywords[:else]}\s*\z/
                EndFilter = /\A\s*#{ConditionKeywords[:end]}\s*\z/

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
                OptionNameFilter = /#{OptionFieldKeywords[:name]}:\s+[\w-]/
                OptionDescriptionFilter = /#{OptionFieldKeywords[:description]}:\s+[\w-]/
                OptionActiveFilter = /\A#{OptionFieldKeywords[:active]}:\s+(#{BoleanGroupFilter})\z/
                OptionDependenciesFilter = /#{OptionFieldKeywords[:dependencies]}:\s*/
                OptionKernelDependenciesFilter = /#{OptionFieldKeywords[:kernelDependencies]}:\s*/

                AllowCodependenciesFilter = DependencyFilter

                def self.fromInformationFile(path : String) : Information
                    file = File.read_lines(path)

                    currentSection = String.new

                    ifArray = Array(Bool).new

                    currentOption = Hash(String, String).new
                    underOptionDependenciesSubSection = false
                    underOptionKernelDependenciesSubSection = false
                    currentOptionDependencies = Array(Dependency).new
                    currentOptionKernelDependencies = Array(String).new

                    port = String.new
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

                        # Close the previous option at the next name, section or end of file.
                        if currentSection == Parser::SectionKeywords[:options] && !currentOption.empty? &&
                           (Parser::OptionNameFilter.matches?(strippedLine) || Parser::SectionKeywords.values.includes?(line) || index == file.size - 1)
                            options << parseOption(currentOption, currentOptionDependencies, currentOptionKernelDependencies)
                            currentOption.clear
                            currentOptionDependencies.clear
                            currentOptionKernelDependencies.clear
                        end

                        if !strippedLine.empty?

                            if Parser::SectionKeywords.values.includes?(line)
                                if line == Parser::SectionKeywords[:providedEnvironment]
                                    raise ArgumentError.new(ProvidedEnvironmentVariable::Default::Invalid % path) if providedSection
                                    providedSection = true
                                end
                                if ResourceSections.includes?(line)
                                    raise ArgumentError.new("Repeated #{line} in #{path}") if resources.has_key?(line)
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
                                when Parser::SectionKeywords[:port]
                                    #It is the line declaration for port
                                    #We ensure the port name pass the filter
                                    if port.empty?
                                        if Parser::PortFilter.matches?(strippedLine)
                                            port = strippedLine
                                        else
                                            raise((ISM::Software::Information::Parser::Default::InvalidPortMessage % {index + 1, path, line}))
                                        end
                                    else
                                        #Port already defined
                                        raise("Line #{index+1}\nFile: #{path}\nInvalid line: #{line}\nThe port has already been defined.")
                                    end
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
                                when Parser::SectionKeywords[:installedFiles]
                                    parseInstalledFile(record: strippedLine, files: installedFiles, path: path, number: index + 1)
                                when Parser::SectionKeywords[:dependencies]
                                    #It is the line declaration for dependencies
                                    #We ensure the dependencies pass the filter
                                    if Parser::DependencyVersionFilter.matches?(strippedLine) || Parser::DependencyVersionWithOptionsFilter.matches?(strippedLine)
                                        if ifArray.size == 0
                                            dependencies.push(parseDependencyDescriptor(strippedLine))
                                        else
                                            if !ifArray.any? { |entry| entry == false}
                                                dependencies.push(parseDependencyDescriptor(strippedLine))
                                            end
                                        end
                                    elsif Parser::IfFilter.matches?(strippedLine)
                                        ifArray.push(parseCondition(conditions: strippedLine.gsub(/\A#{Parser::ConditionKeywords[:if]}\s+/,"")))
                                    elsif Parser::ElsifFilter.matches?(strippedLine)

                                    elsif Parser::ElseFilter.matches?(strippedLine)

                                    elsif Parser::EndFilter.matches?(strippedLine)
                                        if ifArray.size == 0
                                            raise((ISM::Software::Information::Parser::Default::UnmatchedConditionalEndMessage % {index + 1, path, line}))
                                        else
                                            ifArray = ifArray[0..-2]
                                        end
                                    else
                                        raise((ISM::Software::Information::Parser::Default::InvalidDependencyListMessage % {index + 1, path, line}))
                                    end
                                when Parser::SectionKeywords[:kernelDependencies]
                                    #It is the line declaration for kernelDependencies
                                    #We ensure the kernelDependencies pass the filter
                                    if Parser::KernelDependenciesFilter.matches?(strippedLine)
                                        kernelDependencies.push(strippedLine)
                                    else
                                        raise((ISM::Software::Information::Parser::Default::InvalidKernelDependencyListMessage % {index + 1, path, line}))
                                    end
                                when Parser::SectionKeywords[:options]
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
                                        underOptionDependenciesSubSection = true
                                        underOptionKernelDependenciesSubSection = false

                                        currentOptionDependencies.clear
                                    elsif Parser::OptionKernelDependenciesFilter.matches?(strippedLine)
                                        underOptionDependenciesSubSection = false
                                        underOptionKernelDependenciesSubSection = true

                                        currentOptionKernelDependencies.clear
                                    elsif underOptionDependenciesSubSection
                                        if Parser::DependencyVersionFilter.matches?(strippedLine) || Parser::DependencyVersionWithOptionsFilter.matches?(strippedLine)
                                            currentOptionDependencies.push(parseDependencyDescriptor(strippedLine))
                                        else
                                            raise((ISM::Software::Information::Parser::Default::InvalidDependencyListMessage % {index + 1, path, line}))
                                        end
                                    elsif underOptionKernelDependenciesSubSection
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

                    information.resources = resources unless resources.empty?
                    information.indexKernelFiles do |entry|
                        if entry.installationPass.to_s.strip.empty?
                            raise Core::Data::ParseError.new(Default::MissingPass % {entry.path, path})
                        end
                    end

                    if providedSection
                        raise ArgumentError.new(ProvidedEnvironmentVariable::Default::Invalid % path) if providedLines.empty?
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

                    return information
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
                        raise ArgumentError.new(Configuration::Default::Invalid) if file.generatedConfiguration || file.adoptedConfiguration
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
                end

                def self.parseDependencyDescriptor(descriptor : String) : Dependency
                    port = descriptor[1..-1].partition(':').first
                    name = descriptor.gsub("@#{port}:","").partition(/[>=<]+/).first
                    options = descriptor.partition('(').last.gsub(")","").split(",").reject { |entry| entry.empty? }
                    version = descriptor.gsub("@#{port}:#{name}","").partition('(').first

                    return Dependency.new(port,name,version,options)
                end

                #Parse a single comparison
                #Note: no need to check the structure, because was already tested previously
                def self.parseComparison(comparison : String) : Bool
                    comparator = comparison.match(/(#{Parser::ComparatorGroupFilter})/).to_s

                    case comparator
                    when Parser::ComparatorKeywords[:selected]
                        values = comparison.split(/\s+#{Parser::ComparatorKeywords[:selected]}\s+/)

                        stringFilter = /\(\"[\s\S]*\"\)/

                        value1 = values[0].match(/(#{Parser::APIKeywordsGroupFilter})/).to_s
                        keyword1 = value1.gsub(stringFilter,"")
                        string1 = value1.match(stringFilter).to_s[2..-3]

                        case keyword1
                        when Parser::APIKeywords[:component], Parser::APIKeywords[:software]
                            component = keyword1 == Parser::APIKeywords[:component]
                            directory = component ? Path::SettingsComponentsDirectory : Path::SettingsSoftwaresDirectory
                            parts = string1.lchop('@').split(':')
                            port = parts.size == 2 ? parts.first : "*"
                            pattern = File.join(CommandLine::Settings.loadConfiguration.rootPath, directory, port, parts.last, "*", Filename::SoftwareSettings)
                            # A version with only build overrides does not select a dependency.
                            results = Dir.glob(pattern).map do |path|
                                component ? ComponentSettings.load(path: path) : Software::Settings.load(path: path)
                            end.reject { |settings| settings.selectedDependencies.empty? }

                            if results.size > 1
                                raise (Default::AmbiguousComparisonValueMessage % {string1, comparison})
                            elsif results.empty?
                                return false
                            end

                            settings = results.first
                            return settings.selectedDependencies.any? { |entry| entry.downcase == values[1][1..-2].downcase }
                        else
                            raise (ISM::Software::Information::Parser::Default::UnknownKeywordForComparisonText % {keyword1, comparison})
                        end
                    else
                        raise (ISM::Software::Information::Parser::Default::UnknownComparatorForComparisonText % {comparator, comparison})
                    end
                end

                #Parse multiple comparisons with AND comparator
                #Note: no need to check the structure, because was already tested previously
                def self.parseComparisonGroup(conditions : String) : Bool
                    filter = /\s+(?:#{Parser::LogicalKeywords[:and].split.map {|char| "\\#{char}"}.join})\s+/

                    comparisons = conditions.split( filter,
                                                    remove_empty: true)

                    comparisons.each do |comparison|
                        if parseComparison(comparison) == false
                            return false
                        end
                    end

                    return true
                end

                #Parse multiple comparisons with logical comparator (&&,||).
                #Note: no need to check the structure, because was already tested previously
                def self.parseCondition(conditions : String) : Bool
                    filter = /\s+(?:#{Parser::LogicalKeywords[:or].split.map {|char| "\\#{char}"}.join})\s+/

                    comparisonGroups = conditions.split(filter,
                                                        remove_empty: true)

                    comparisonGroups.each do |comparisonGroup|
                        if parseComparisonGroup(comparisonGroup) == true
                            return true
                        end
                    end

                    return false
                end

                def self.appendLineToFile(line : String, path : String)
                    File.write(path,"#{line}\n", mode: "a")
                end

            end

        end

    end

end
