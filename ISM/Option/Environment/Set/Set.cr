module ISM
    module Option
        class Environment
            class Set < Action

                def initialize
                    super(shortText: Default::ShortText, longText: Default::LongText, description: Default::Description,
                          usage: Default::Usage, minimumArguments: Default::MinimumArguments, examples: [Default::Usage])
                end

                def start
                    perform do |preferences|
                        modify(preferences: preferences, name: ARGV[2], value: ARGV[3])
                    end
                rescue ismFailure
                    ISM::Error.propagate(ismFailure)
                end
            end
        end
    end
end
