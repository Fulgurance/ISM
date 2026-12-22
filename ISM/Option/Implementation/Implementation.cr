module ISM

    module Option

        class Implementation < CommandLine::Option
            module Default
                Kind = "Implementation"
                Heading = "Implementations"
                Short = "-i"
                Name = "implementation"
                Description = "Find the software that supplies a required feature."
                Usage = "ism implementation [name] [action]"
                Show = "show"
                ShowShort = "-s"
                ShowDescription = "List implementations or inspect one."
                ShowUsage = "ism implementation [name] show"
                ListExample = "ism implementation show"
                ShowExample = "ism implementation Argp show"
            end

            def initialize
                super(shortText: Implementation::Default::Short, longText: Implementation::Default::Name, description: Implementation::Default::Description,
                            options: [Show.new] of CommandLine::Option,
                            usage: Implementation::Default::Usage, examples: [Implementation::Default::ListExample, Implementation::Default::ShowExample])
            end

            def showHelp
                Core::Interface.menu(name: Implementation::Default::Heading, description: @description, options: @options, examples: @examples)
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end
        end

    end

end
