module ISM

    module Option

        class Settings

            class Target

                class SetParallelism < CommandLine::Option

                    def initialize
                        super(  Default::ShortText,
                                Default::LongText,
                                Default::Description,
                                usage: Default::Usage,
                                examples: Default::Examples,
                                minimumArguments: 1)
                    rescue failure
                        ISM::Error.propagate(failure)
                    end

                    def start
                        previous = Ism.hostSettings.targetSettings.parallelism

                        Ism.hostSettings.setParallelism(value: ARGV.last, target: true)
                        Core::Interface.setting(label: Default::Label, previous: previous, current: Ism.hostSettings.targetSettings.parallelism, forTarget: true)
                    rescue ismFailure
                        ISM::Error.propagate(ismFailure)
                    end

                end
            end
        end
    end
end
