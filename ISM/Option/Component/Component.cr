module ISM
    module Option
        class Component < CommandLine::Option

            def initialize
                super(shortText: Component::Default::Short, longText: Component::Default::Name, description: Component::Default::Description,
                            options: [Show.new, SetupAll.new, Search.new, Enable.new, Disable.new, SetDefault.new] of CommandLine::Option,
                            usage: Component::Default::Usage, examples: [Component::Default::ListExample, Component::Default::SetupUsage, Component::Default::SearchExample, Component::Default::EnableExample, Component::Default::SetDefaultExample])
            end

            def showHelp
                Core::Interface.menu(name: Component::Default::Heading, description: @description, options: @options, examples: @examples)
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end
        end
    end
end
