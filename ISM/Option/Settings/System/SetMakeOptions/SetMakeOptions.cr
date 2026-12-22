module ISM
    module Option
        class Settings
            class System
                class SetMakeOptions < CommandLine::Option

                    def initialize
                        super(  Default::ShortText,
                                Default::LongText,
                                Default::Description,
                                usage: Default::Usage,
                                examples: Default::Examples,
                                minimumArguments: 1)
                    end

                    def start
                        previous = Ism.settings.makeOptions(relatedToChroot: false)
                        Ism.settings.setMakeOptions(ARGV.last)
                        Core::Interface.setting(label: Default::Label, previous: previous, current: Ism.settings.makeOptions(relatedToChroot: false), chroot: false)
                    rescue ismFailure
                        ISM::Error.propagate(ismFailure)
                    end

                end
            end
        end
    end
end
