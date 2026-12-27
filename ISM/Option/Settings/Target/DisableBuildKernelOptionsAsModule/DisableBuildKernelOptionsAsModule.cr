module ISM

    module Option

        class Settings

            class Target

                class DisableBuildKernelOptionsAsModule < CommandLine::Option

                    def initialize
                        super(  Default::ShortText,
                                Default::LongText,
                                Default::Description,
                                usage: Default::Usage,
                                examples: Default::Examples)
                    end

                    def start
                        previous = Ism.hostSettings.targetSettings.buildKernelOptionsAsModule
                        Ism.hostSettings.setTargetBuildKernelOptionsAsModule(false)
                        Core::Interface.setting(label: Default::Label, previous: previous, current: Ism.hostSettings.targetSettings.buildKernelOptionsAsModule, forTarget: true)
                    rescue ismFailure
                        ISM::Error.propagate(ismFailure)
                    end

                end
            end
        end
    end
end
