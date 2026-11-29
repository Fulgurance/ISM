module ISM

    module Option

        class System

            class Component

                class SetupAll < CommandLine::Option

                    module Default

                        ShortText = "-sa"
                        LongText = "setupall"
                        Description = "Set up all components with default values, overwriting their existing configurations."
                        Text = "Setting up all components with default values. The base is ready."

                    end

                    def initialize
                        super(  Default::ShortText,
                                Default::LongText,
                                Default::Description)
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
