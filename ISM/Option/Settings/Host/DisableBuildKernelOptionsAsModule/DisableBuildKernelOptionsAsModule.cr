module ISM

    module Option

        class Settings

            class Host

                class DisableBuildKernelOptionsAsModule < CommandLine::Option

                    def initialize
                        super(  Default::ShortText,
                                Default::LongText,
                                Default::Description,
                                usage: Default::Usage,
                                examples: Default::Examples)
                    end

                    def start
                        previous = Ism.hostSettings.buildKernelOptionsAsModule(forTarget: false)
                        Ism.hostSettings.setBuildKernelOptionsAsModule(false)
                        Core::Interface.setting(label: Default::Label, previous: previous, current: Ism.hostSettings.buildKernelOptionsAsModule(forTarget: false), forTarget: false)
                    rescue ismFailure
                        ISM::Error.propagate(ismFailure)
                    end

                end
            end
        end
    end
end
