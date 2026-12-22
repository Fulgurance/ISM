module ISM

    module Option

        class Plan < CommandLine::Option
            module Default
                Heading = "System plan"
                Short              = "-pl"
                Name               = "plan"
                Description        = "Review and apply changes to your system."
                Usage              = "ism plan [command]"
                ShowUsage          = "ism plan show"
                ResolveUsage       = "ism plan resolve"
                ShowShort          = "-s"
                ShowName           = "show"
                ShowDescription    = "Compare selected and applied components."
                ResolveShort       = "-r"
                ResolveName        = "resolve"
                ResolveDescription = "Apply the selected configuration."
                UpdateShort        = "-u"
                UpdateName         = "update"
                UpdateDescription  = "Apply changes and update installed software."
                UpdateUsage        = "ism plan update"
            end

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
