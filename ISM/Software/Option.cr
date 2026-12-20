module ISM

    class Software

        class Option
            include ConditionalRequirements

            def_clone


            property name : String
            property description : String
            property active : Bool
            setter dependencies : Array(Software::Dependency)
            setter kernelDependencies : Array(String)

            def kernelDependencies : Array(String)
                effective(@kernelDependencies, true, @active)
            end

            def initialize( @name = String.new,
                            @description = String.new,
                            @active = false,
                            @dependencies = Array(Software::Dependency).new,
                            @kernelDependencies = Array(String).new)
            end

            def == (other : Software::Option) : Bool
                return @name == other.name && @active == other.active
            end

            def self.isPassName(optionName : String) : Bool
                return optionName.starts_with?(/Pass[0-9]/)

                rescue exception
                    ISM::Error.show(className: "ISM::Software::Option",
                                    functionName: "isPassName",
                                    errorTitle: "Execution failure",
                                    error: "Failed to execute the function",
                                    exception: exception)
            end

            def isPass : Bool
                return self.class.isPassName(@name)

                rescue exception
                    ISM::Error.show(className: "ISM::Software::Option",
                                    functionName: "isPass",
                                    errorTitle: "Execution failure",
                                    error: "Failed to execute the function",
                                    exception: exception)
            end

            def dependencies(allowDeepSearch = false, includeInstalled = false) : Array(Software::Dependency)
                result = Array(Software::Dependency).new

                Ism.registry.expand(effective(@dependencies, false, @active)).each do |dependency|
                    if includeInstalled || allowDeepSearch || !Ism.softwareIsInstalled(dependency.information)
                        result.push(dependency)
                    end
                end

                return result

                rescue exception
                    ISM::Error.show(className: "ISM::Software::Option",
                                    functionName: "dependencies",
                                    errorTitle: "Execution failure",
                                    error: "Failed to execute the function",
                                    exception: exception)
            end

        end

    end

end
