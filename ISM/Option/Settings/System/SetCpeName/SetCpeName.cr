module ISM
    module Option
        class Settings
            class System
                class SetCpeName < CommandLine::Option

                    def initialize
                        super(  Default::ShortText,
                                Default::LongText,
                                Default::Description,
                                usage: Default::Usage,
                                examples: Default::Examples,
                                minimumArguments: 1)
                    end

                    def start
                        previous = Ism.settings.systemCpeName(relatedToChroot: false)
                        Ism.settings.setSystemCpeName(ARGV.last)
                        Core::Interface.setting(label: Default::Label, previous: previous, current: Ism.settings.systemCpeName(relatedToChroot: false), chroot: false)
                    rescue ismFailure
                        ISM::Error.propagate(ismFailure)
                    end

                end
            end
        end
    end
end
