module ISM

    module Option

        class Settings

            class Target

                class EnableAutoDeployServices < CommandLine::Option

                    def initialize
                        super(  Default::ShortText,
                                Default::LongText,
                                Default::Description,
                                usage: Default::Usage,
                                examples: Default::Examples)
                    end

                    def start
                        previous = Ism.hostSettings.targetSettings.autoDeployServices
                        Ism.hostSettings.setTargetAutoDeployServices(true)
                        Core::Interface.setting(label: Default::Label, previous: previous, current: Ism.hostSettings.targetSettings.autoDeployServices, forTarget: true)
                    rescue ismFailure
                        ISM::Error.propagate(ismFailure)
                    end

                end
            end
        end
    end
end
