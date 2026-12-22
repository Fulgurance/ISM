module ISM

    module Option

        class Plan

            class Resolve < CommandLine::Option
                def initialize
                    super(shortText: Plan::Default::ResolveShort, longText: Plan::Default::ResolveName, description: Plan::Default::ResolveDescription, usage: Plan::Default::ResolveUsage, examples: [Plan::Default::ResolveUsage])
                end

                def start
                    Ism.resolvePlan(update: false)
                rescue ismFailure
                    ISM::Error.propagate(ismFailure)
                end
            end

        end

    end

end
