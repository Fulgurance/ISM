module ISM
    module Option
        class Settings
            class Chroot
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
                        Ism.settings.setChrootBuildKernelOptionsAsModule(false)
                        Core::Interface.setting(label: Default::Label, previous: previous, current: Ism.settings.targetSecuritySettings.buildKernelOptionsAsModule, chroot: true)
                    rescue ismFailure
                        ISM::Error.propagate(ismFailure)
                    end

                end
            end
        end
    end
end
