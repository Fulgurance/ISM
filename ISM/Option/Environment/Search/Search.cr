module ISM
    module Option
        class Environment
            class Search < Action

                def initialize
                    super(shortText: Default::ShortText, longText: Default::LongText, description: Default::Description,
                          usage: Default::Usage, minimumArguments: Default::MinimumArguments, examples: [Default::Usage])
                end

                def start
                    perform do |preferences|
                        display(preferences: preferences, query: ARGV[2].downcase)
                    end
                rescue ismFailure
                    ISM::Error.propagate(ismFailure)
                end
            end
        end
    end
end
