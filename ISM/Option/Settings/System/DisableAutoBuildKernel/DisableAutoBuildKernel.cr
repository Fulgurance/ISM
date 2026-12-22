module ISM
    module Option
        class Settings
            class System
                class DisableAutoBuildKernel < CommandLine::Option

                    def initialize
                        super(  Default::ShortText,
                                Default::LongText,
                                Default::Description,
                                usage: Default::Usage,
                                examples: Default::Examples)
                    end

                    def start
                        previous = Ism.settings.autoBuildKernel(relatedToChroot: false)
                        Ism.settings.setAutoBuildKernel(false)
                        Core::Interface.setting(label: Default::Label, previous: previous, current: Ism.settings.autoBuildKernel(relatedToChroot: false), chroot: false)
                    rescue ismFailure
                        ISM::Error.propagate(ismFailure)
                    end

                end
            end
        end
    end
end
