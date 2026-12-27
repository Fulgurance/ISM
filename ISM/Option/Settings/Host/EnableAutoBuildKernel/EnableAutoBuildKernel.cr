module ISM

    module Option

        class Settings

            class Host

                class EnableAutoBuildKernel < CommandLine::Option

                    def initialize
                        super(  Default::ShortText,
                                Default::LongText,
                                Default::Description,
                                usage: Default::Usage,
                                examples: Default::Examples)
                    end

                    def start
                        previous = Ism.settings.autoBuildKernel(forTarget: false)
                        Ism.settings.setAutoBuildKernel(true)
                        Core::Interface.setting(label: Default::Label, previous: previous, current: Ism.settings.autoBuildKernel(forTarget: false), forTarget: false)
                    rescue ismFailure
                        ISM::Error.propagate(ismFailure)
                    end

                end
            end
        end
    end
end
