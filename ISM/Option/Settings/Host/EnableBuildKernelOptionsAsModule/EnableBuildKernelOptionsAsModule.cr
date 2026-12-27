module ISM

    module Option

        class Settings

            class Host

                class EnableBuildKernelOptionsAsModule < CommandLine::Option

                    def initialize
                        super(  Default::ShortText,
                                Default::LongText,
                                Default::Description,
                                usage: Default::Usage,
                                examples: Default::Examples)
                    end

                    def start
                        previous = Ism.settings.buildKernelOptionsAsModule(forTarget: false)
                        Ism.settings.setBuildKernelOptionsAsModule(true)
                        Core::Interface.setting(label: Default::Label, previous: previous, current: Ism.settings.buildKernelOptionsAsModule(forTarget: false), forTarget: false)
                    rescue ismFailure
                        ISM::Error.propagate(ismFailure)
                    end

                end
            end
        end
    end
end
