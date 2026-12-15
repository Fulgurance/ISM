module ISM

    module Option

        class System

            class Component

                class SetupAll < CommandLine::Option

                    module Default

                        ShortText = "-sa"
                        LongText = "setupall"
                        Description = "Reset all components to their defaults, overwriting existing configurations."
                        Usage = "#{CommandLine::Default::Name} system component setupall"
                        Examples = Array(String){"#{CommandLine::Default::Name} system component setupall"}
                        Text = "Setting up all components with default values. The base is ready."

                    end

                    def initialize
                        super(  Default::ShortText,
                                Default::LongText,
                                Default::Description,
                                usage: Default::Usage,
                                examples: Default::Examples)
                    end

                    def start
                        ISM::Core::Notification.runningProcess(Default::Text)

                        Ism.components.each do |component|
                            component.writeConfiguration(component.settingsFilePath)
                        end
                    end

                end

            end

        end

    end

end
