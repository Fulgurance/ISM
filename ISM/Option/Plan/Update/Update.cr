module ISM

    module Option

        class Plan

            class Update < CommandLine::Option
                def initialize
                    super(shortText: Plan::Default::UpdateShort, longText: Plan::Default::UpdateName, description: Plan::Default::UpdateDescription, usage: Plan::Default::UpdateUsage, examples: [Plan::Default::UpdateUsage])
                end

                def start
                    Ism.resolvePlan(update: true)
                rescue ismFailure
                    ISM::Error.propagate(ismFailure)
                end
            end

        end

    end

end
