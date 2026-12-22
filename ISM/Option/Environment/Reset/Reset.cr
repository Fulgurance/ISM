module ISM

    module Option

        class Environment

            class Reset < Action
                module Default
                    ShortText = "-r"
                    LongText = Environment::Default::Reset
                    Description = "Restore automatic selection."
                    Usage = "ism environment reset [variable]"
                    MinimumArguments = 1
                end

                def initialize
                    super(shortText: Default::ShortText, longText: Default::LongText, description: Default::Description,
                          usage: Default::Usage, minimumArguments: Default::MinimumArguments, examples: [Default::Usage])
                end

                def start
                    perform do |preferences|
                        modify(preferences: preferences, name: ARGV[2], value: nil)
                    end
                rescue ismFailure
                    ISM::Error.propagate(ismFailure)
                end
            end

        end

    end

end
