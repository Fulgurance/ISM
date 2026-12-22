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

        end
    end
end
