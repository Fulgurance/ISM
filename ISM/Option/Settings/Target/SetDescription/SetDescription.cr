module ISM

    module Option

        class Settings

            class Target

                class SetDescription < CommandLine::Option

                    def initialize
                        super(  Default::ShortText,
                                Default::LongText,
                                Default::Description,
                                usage: Default::Usage,
                                examples: Default::Examples,
                                minimumArguments: 1)
                    end

                    def start
                        previous = Ism.hostSettings.targetSettings.systemDescription
                        Ism.hostSettings.setTargetSystemDescription(ARGV.last)
                        Core::Interface.setting(label: Default::Label, previous: previous, current: Ism.hostSettings.targetSettings.systemDescription, forTarget: true)
                    rescue ismFailure
                        ISM::Error.propagate(ismFailure)
                    end

                end
            end
        end
    end
end
