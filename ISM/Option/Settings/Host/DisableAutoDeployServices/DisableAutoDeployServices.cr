module ISM

    module Option

        class Settings

            class Host

                class DisableAutoDeployServices < CommandLine::Option

                    def initialize
                        super(  Default::ShortText,
                                Default::LongText,
                                Default::Description,
                                usage: Default::Usage,
                                examples: Default::Examples)
                    end

                    def start
                        previous = Ism.settings.autoDeployServices(forTarget: false)
                        Ism.settings.setAutoDeployServices(false)
                        Core::Interface.setting(label: Default::Label, previous: previous, current: Ism.settings.autoDeployServices(forTarget: false), forTarget: false)
                    rescue ismFailure
                        ISM::Error.propagate(ismFailure)
                    end

                end
            end
        end
    end
end
