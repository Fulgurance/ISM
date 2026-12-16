module ISM

    module Option

        class System

            class Component

                class Setup < CommandLine::Option

                    module Default

                        ShortText = "-s"
                        LongText = "setup"
                        Description = "Reset one component to its defaults, overwriting its configuration."
                        Usage = "#{CommandLine::Default::Name} system component setup [componentname]"
                        Examples = Array(String){"#{CommandLine::Default::Name} system component setup DisplayManager"}
                        Text1 = "Setting up "
                        Text2 = ". The component is ready."

                    end

                    def initialize
                        super(  Default::ShortText,
                                Default::LongText,
                                Default::Description,
                                usage: Default::Usage,
                                examples: Default::Examples,
                                minimumArguments: 1)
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
                                Ism.exitProgram(code: ISM::Core::ExitCode::UnknownComponent)
                            end

                            matchingComponent.writeConfiguration(matchingComponent.settingsFilePath)

                            ISM::Core::Notification.runningProcess(   "#{Default::Text1}#{("@#{matchingComponent.port}").colorize(ISM::Core::Colour::Default::Red)}:#{matchingComponent.name.colorize(ISM::Core::Colour::Default::Green)}#{Default::Text2}")
                        end

                    end

                end

            end

        end

    end

end
