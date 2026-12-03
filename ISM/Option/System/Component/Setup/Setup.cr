module ISM

    module Option

        class System

            class Component

                class Setup < CommandLine::Option

                    module Default

                        ShortText = "-s"
                        LongText = "setup"
                        Description = "Set up one component with default values, overwriting its existing configuration."
                        Text1 = "Setting up "
                        Text2 = ". The component is ready."

                    end

                    def initialize
                        super(  Default::ShortText,
                                Default::LongText,
                                Default::Description)
                    end

                    def start
                        if ARGV.size == 3
                            showHelp
                        else
                            userRequest = ARGV[3]
                            matchingComponent = ISM::Software::Information.new

                            Ism.components.each do |component|
                                if component.fullName.downcase == userRequest.downcase || component.name.downcase == userRequest.downcase
                                    matchingComponent = component
                                    break
                                end
                            end

                            #No match found
                            if !matchingComponent.isValid
                                ISM::Core::Notification.noMatchFound([userRequest])
                                Ism.exitProgram
                            end

                            matchingComponent.writeConfiguration(matchingComponent.settingsFilePath)

                            ISM::Core::Notification.runningProcess(   Default::Text1 +
                                                            "#{("@"+matchingComponent.port).colorize(ISM::Core::Colour::Default::Red)}:#{matchingComponent.name.colorize(ISM::Core::Colour::Default::Green)}" +
                                                            Default::Text2)
                        end

                    end

                end

            end

        end

    end

end
