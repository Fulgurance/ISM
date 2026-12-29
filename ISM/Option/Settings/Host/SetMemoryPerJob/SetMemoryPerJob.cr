module ISM

    module Option

        class Settings

            class Host

                class SetMemoryPerJob < CommandLine::Option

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
                        previous = Ism.hostSettings.memoryPerJob

                        Ism.hostSettings.setMemoryPerJob(value: ARGV.last, target: false)
                        Core::Interface.setting(label: Default::Label, previous: previous, current: Ism.hostSettings.memoryPerJob, forTarget: false)
                    rescue ismFailure
                        ISM::Error.propagate(ismFailure)
                    end

                end
            end
        end
    end
end
