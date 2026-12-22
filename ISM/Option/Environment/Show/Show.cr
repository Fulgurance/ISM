module ISM
    module Option
        class Environment
            class Show < Action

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
