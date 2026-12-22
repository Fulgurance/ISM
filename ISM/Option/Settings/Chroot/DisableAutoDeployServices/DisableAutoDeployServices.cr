module ISM
    module Option
        class Settings
            class Chroot
                class DisableAutoDeployServices < CommandLine::Option

                    def initialize
                        super(  Default::ShortText,
                                Default::LongText,
                                Default::Description,
                                usage: Default::Usage,
                                examples: Default::Examples)
                    end

                    def start
                        previous = Ism.settings.targetSecuritySettings.autoDeployServices
                        Ism.settings.setChrootAutoDeployServices(false)
                        Core::Interface.setting(label: Default::Label, previous: previous, current: Ism.settings.targetSecuritySettings.autoDeployServices, chroot: true)
                    rescue ismFailure
                        ISM::Error.propagate(ismFailure)
                    end

                end
            end
        end
    end
end
