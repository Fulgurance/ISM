module ISM

    module Option

        class Settings

            class Host

                class SetId < CommandLine::Option

                    def initialize
                        super(  Default::ShortText,
                                Default::LongText,
                                Default::Description,
                                usage: Default::Usage,
                                examples: Default::Examples,
                                minimumArguments: 1)
                    end

                    def start
                        previous = Ism.settings.systemId(forTarget: false)
                        Ism.settings.setSystemId(ARGV.last)
                        Core::Interface.setting(label: Default::Label, previous: previous, current: Ism.settings.systemId(forTarget: false), forTarget: false)
                    rescue ismFailure
                        ISM::Error.propagate(ismFailure)
                    end

                end
            end
        end
    end
end
