module ISM

    module Option

        class Environment

            class Show < Action
                module Default
                    ShortText = "-s"
                    LongText = Environment::Default::Show
                    Description = "Show system and build variables."
                    Usage = "ism environment show"
                    MinimumArguments = 0
                end

                def initialize
                    super(shortText: Default::ShortText, longText: Default::LongText, description: Default::Description,
                          usage: Default::Usage, minimumArguments: Default::MinimumArguments, examples: [Default::Usage])
                end

                def start
                    perform do |preferences|
                        display(preferences: preferences, query: nil)
                    end
                rescue ismFailure
                    ISM::Error.propagate(ismFailure)
                end
            end

        end

    end

end
