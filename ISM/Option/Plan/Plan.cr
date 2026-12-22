module ISM
    module Option
        class Plan < CommandLine::Option

            def initialize
                super(shortText: Plan::Default::Short, longText: Plan::Default::Name, description: Plan::Default::Description,
                    options: [Show.new, Resolve.new, Update.new, Clean.new] of CommandLine::Option,
                    usage: Plan::Default::Usage, examples: [Plan::Default::ShowUsage, Plan::Default::ResolveUsage])
            end

            def showHelp
                Core::Interface.menu(name: Plan::Default::Heading, description: @description, options: @options, examples: @examples)
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end
        end
    end
end
