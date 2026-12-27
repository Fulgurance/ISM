module ISM

    module Option

        class Settings

            class Host

                class SetAbi < CommandLine::Option

                    def initialize
                        super(  Default::ShortText,
                                Default::LongText,
                                Default::Description,
                                usage: Default::Usage,
                                examples: Default::Examples,
                                minimumArguments: 1)
                    end

                    def start
                        previous = Ism.hostSettings.abi(forTarget: false)
                        Ism.hostSettings.setAbi(ARGV.last)
                        Core::Interface.setting(label: Default::Label, previous: previous, current: Ism.hostSettings.abi(forTarget: false), forTarget: false)
                    rescue ismFailure
                        ISM::Error.propagate(ismFailure)
                    end

                end
            end
        end
    end
end
