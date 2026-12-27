module ISM
    class Software
        class Information

            def toInformationFile(path : String)
                Dir.mkdir_p(path: File.dirname(path))
                File.write(filename: path, content: informationText)
            rescue failure
                ISM::Error.propagate(failure)
            end

            def informationText : String
                output = IO::Memory.new

                Parser::SectionKeywords.values.each do |section|

                    if lines = @resources[section]?
                        output.puts(section)
                        lines.each { |line| output.puts(line) }
                        next
                    end
                    if ResourceSections.includes?(section)
                        next
                    end
                    case section
                    when Parser::SectionKeywords[:name]
                        output.puts(section)
                        output.puts("    #{@name}")
                    when Parser::SectionKeywords[:version]
                        output.puts(section)
                        output.puts("    #{@version}")
                    when Parser::SectionKeywords[:architectures]
                        if @architectures.empty?
                            next
                        end
                        output.puts(section)

                        @architectures.each do |architecture|
                            output.puts("    #{architecture}")
                        end
                    when Parser::SectionKeywords[:description]
                        if @description.empty?
                            next
                        end
                        output.puts(section)
                        output.puts("    #{@description}")
                    when Parser::SectionKeywords[:website]
                        if @website.empty?
                            next
                        end
                        output.puts(section)
                        output.puts("    #{@website}")
                    when Parser::SectionKeywords[:providedEnvironment]
                        if !@providedEnvironment.empty?
                            output.puts(section)
                            @providedEnvironment.each_with_index do |variable, index|
                                if index > 0
                                    output.puts("")
                                end
                                output.puts("    name: #{variable.name}")
                                output.puts("    value: #{variable.value}")
                                output.puts("    operation: #{variable.operation}")
                                output.puts("    scope: #{variable.scope}")
                            end
                        end
                    when Parser::SectionKeywords[:builtExcludedDependencies]
                        unless @builtExcludedDependencies.empty?
                            output.puts(section)
                            @builtExcludedDependencies.each do |entry|
                                output.puts("    #{entry}")
                            end
                        end
                    when Parser::SectionKeywords[:builtAdditionalDependencies]
                        unless @builtAdditionalDependencies.empty?
                            output.puts(section)
                            @builtAdditionalDependencies.each do |entry|
                                output.puts("    #{entry}")
                            end
                        end
                    when Parser::SectionKeywords[:providerFingerprint]
                        unless @providerFingerprint.empty? || @buildEnvironmentDigest.empty?
                            output.puts(section)
                            output.puts("    #{@providerFingerprint}")
                        end
                    when Parser::SectionKeywords[:buildEnvironmentDigest]
                        if !@buildEnvironmentDigest.empty?
                            output.puts(section)
                            output.puts("    #{@buildEnvironmentDigest}")
                        end
                    when Parser::SectionKeywords[:appliedPatches]
                        if !@appliedPatches.empty?
                            Core::Data.writeField(io: output, name: section, value: @appliedPatches)
                        end
                    when Parser::SectionKeywords[:configurationDefaults]
                        if !@configurationDefaults.empty?
                            Core::Data.writeField(io: output, name: section, value: @configurationDefaults)
                        end
                    when Parser::SectionKeywords[:configurationHistory]
                        if !@configurationHistory.empty?
                            Core::Data.writeField(io: output, name: section, value: @configurationHistory)
                        end
                    when Parser::SectionKeywords[:configurationChanges]
                        if !@configurationChanges.empty?
                            Core::Data.writeField(io: output, name: section, value: @configurationChanges)
                        end
                    when Parser::SectionKeywords[:buildDependencies]
                        requirements = buildRequirements

                        unless requirements.empty?
                            output.puts(section)
                            requirements.each do |dependency|
                                output.puts("    #{dependency.fullName}#{dependency.versionDescriptor}#{dependency.options.empty? ? "" : "(#{dependency.options.join(",")})"}")
                            end
                        end
                    when Parser::SectionKeywords[:dependencies]
                        requirements = recipeDependencies

                        if requirements.all? { |dependency| @builtExcludedDependencies.includes?(dependency.fullName) }
                            next
                        end
                        output.puts(section)

                        requirements.each do |dependency|
                            if @builtExcludedDependencies.includes?(dependency.fullName)
                                next
                            end
                            output.puts("    @#{dependency.port}:#{dependency.name}#{dependency.versionDescriptor}#{dependency.options.empty? ? "" : "(#{dependency.options.join(",")})"}")
                        end
                    when Parser::SectionKeywords[:kernelDependencies]
                        kernelRequirements = effective(@kernelDependencies, true)

                        if kernelRequirements.empty?
                            next
                        end
                        output.puts(section)

                        kernelRequirements.each do |kernelDependency|
                            output.puts("    #{kernelDependency}")
                        end
                    when Parser::SectionKeywords[:options]
                        if @options.empty?
                            next
                        end
                        output.puts(section)

                        @options.each do |option|
                            output.puts("    #{Parser::OptionKeywords[:name]}: #{option.name}")
                            output.puts("    #{Parser::OptionKeywords[:description]}: #{option.description}")
                            # Always save the resolved state, including disabled options.
                            output.puts("    #{Parser::OptionKeywords[:active]}: #{option.active ? Parser::BoleanKeywords[:true] : Parser::BoleanKeywords[:false]}")

                            requirements = option.dependencies(includeInstalled: true)

                            unless requirements.empty?
                                output.puts("    #{Parser::OptionKeywords[:dependencies]}:")
                            end
                            requirements.each do |dependency|
                                output.puts("        @#{dependency.port}:#{dependency.name}#{dependency.versionDescriptor}#{dependency.options.empty? ? "" : "(#{dependency.options.join(",")})"}")
                            end

                            builds = option.buildRequirements(enabled: option.active)

                            unless builds.empty?
                                output.puts("    #{Parser::OptionKeywords[:buildDependencies]}:")
                                builds.each do |dependency|
                                    output.puts("        #{dependency.fullName}#{dependency.versionDescriptor}#{dependency.options.empty? ? "" : "(#{dependency.options.join(",")})"}")
                                end
                            end

                            optionKernel = option.kernelDependencies

                            unless optionKernel.empty?
                                output.puts("    #{Parser::OptionKeywords[:kernelDependencies]}:")
                            end
                            optionKernel.each do |kernelDependency|
                                output.puts("        #{kernelDependency}")
                            end

                            output.puts("")
                        end
                    when Parser::SectionKeywords[:uniqueDependencies]
                        if @uniqueDependencies.empty?
                            next
                        end
                        output.puts(section)

                        @uniqueDependencies.each do |uniqueSet|
                            output.puts("    #{uniqueSet.join(",")}")
                        end
                    when Parser::SectionKeywords[:optionGroups]
                        if @optionGroups.empty?
                            next
                        end
                        output.puts(section)

                        @optionGroups.each do |group|
                            group.lines.each do |line|
                                output.puts(line)
                            end

                            output.puts("")
                        end
                    when Parser::SectionKeywords[:selectedDependencies]
                        if @selectedDependencies.empty?
                            next
                        end
                        output.puts(section)

                        output.puts("    #{@selectedDependencies.join(",")}")
                    when Parser::SectionKeywords[:allowCodependencies]
                        if @allowCodependencies.empty?
                            next
                        end
                        output.puts(section)

                        @allowCodependencies.each do |codependency|
                            output.puts("    #{codependency}")
                        end
                    else
                        raise "Unknown section: #{section}.Aborted !"
                    end
                end

                output.to_s
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

        end
    end
end
