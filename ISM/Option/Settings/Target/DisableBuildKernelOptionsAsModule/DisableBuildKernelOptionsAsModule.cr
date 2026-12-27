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
                        previous = Ism.settings.targetSecuritySettings.buildKernelOptionsAsModule
                        Ism.settings.setTargetBuildKernelOptionsAsModule(false)
                        Core::Interface.setting(label: Default::Label, previous: previous, current: Ism.settings.targetSecuritySettings.buildKernelOptionsAsModule, forTarget: true)
                    rescue ismFailure
                        ISM::Error.propagate(ismFailure)
                    end

                end
            end
        end
    end
end
