module ISM

    module Option

        class Environment

            class Search < Action
                module Default
                    ShortText = "-se"
                    LongText = Environment::Default::Search
                    Description = "Find variables and providers."
                    Usage = "ism environment search [query]"
                    MinimumArguments = 1
                end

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
