module ISM

    module Option

        class Settings

            class Target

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
                        previous = Ism.hostSettings.targetSettings.memoryPerJob

                        Ism.hostSettings.setMemoryPerJob(value: ARGV.last, target: true)
                        Core::Interface.setting(label: Default::Label, previous: previous, current: Ism.hostSettings.targetSettings.memoryPerJob, forTarget: true)
                    rescue ismFailure
                        ISM::Error.propagate(ismFailure)
                    end

                end
            end
        end
    end
end
