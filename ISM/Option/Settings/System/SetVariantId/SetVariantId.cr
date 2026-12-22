module ISM
    module Option
        class Settings
            class System
                class SetVariantId < CommandLine::Option

                    def initialize
                        super(  Default::ShortText,
                                Default::LongText,
                                Default::Description,
                                usage: Default::Usage,
                                examples: Default::Examples,
                                minimumArguments: 1)
                    end

                    def start
                        previous = Ism.settings.systemVariantId(relatedToChroot: false)
                        Ism.settings.setSystemVariantId(ARGV.last)
                        Core::Interface.setting(label: Default::Label, previous: previous, current: Ism.settings.systemVariantId(relatedToChroot: false), chroot: false)
                    rescue ismFailure
                        ISM::Error.propagate(ismFailure)
                    end

                end
            end
        end
    end
end
