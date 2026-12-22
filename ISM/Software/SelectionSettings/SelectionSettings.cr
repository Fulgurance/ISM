module ISM
    class Software
        # Keep explicit choices independent of the current defaults in Information.inf.
        module SelectionSettings

            getter enabledOptions = Array(String).new
            getter disabledOptions = Array(String).new
            getter selectedDependencies = Array(String).new

            # For example, selecting a different pass replaces the former explicit pass.
            def record(software : Information, optionName : String? = nil)
                if optionName
                    @enabledOptions.delete(optionName)
                    @disabledOptions.delete(optionName)

                    if software.options.any? { |option| option.name == optionName && option.active }
                        @enabledOptions.reject! do |name|
                            software.options.any? { |option| option.name == name && !option.active }
                        end
                        @enabledOptions << optionName
                    else
                        @disabledOptions << optionName
                    end
                end

                @selectedDependencies = software.selectedDependencies.dup
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            def apply(software : Information)
                @disabledOptions.each do |name|
                    if software.optionExist(name)
                        software.disableOption(name)
                    end
                end

                @enabledOptions.each do |name|
                    if software.optionExist(name)
                        software.enableOption(name)
                    end
                end

                @selectedDependencies.each do |name|
                    software.selectUniqueDependency(name)
                end
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            def save(path : String)
                Dir.mkdir_p(File.dirname(path))
                Core::OperationGuard.publishConfiguration(path: path, configuration: self)
                Ism.invalidateSoftwareSettings
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

        end
    end
end
