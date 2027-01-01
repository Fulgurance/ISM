module ISM
    module Option
        class Software
            class Rebuild < Install

                def initialize
                    super(shortText: Default::RebuildShort, longText: Default::RebuildName, description: Default::RebuildDescription,
                        usage: Default::RebuildUsage, examples: [Default::RebuildExample])
                end

                def start
                    install(temporary: false, withoutCheckpoint: true)
                rescue ismFailure
                    ISM::Error.propagate(ismFailure)
                end
            end
        end
    end
end
