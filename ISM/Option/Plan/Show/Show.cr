module ISM

    module Option

        class Plan

            class Show < CommandLine::Option
                def initialize
                    super(shortText: Plan::Default::ShowShort, longText: Plan::Default::ShowName, description: Plan::Default::ShowDescription, usage: Plan::Default::ShowUsage, examples: [Plan::Default::ShowUsage])
                end

                def start
                    Ism.showPlan
                rescue ismFailure
                    ISM::Error.propagate(ismFailure)
                end
            end

        end

    end

end
