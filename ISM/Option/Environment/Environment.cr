module ISM
    module Option
        class Environment < CommandLine::Option
            alias Registry = ISM::Core::Environment
            alias View = ISM::Core::Display
            alias Paint = ISM::Core::Colour::Default

            def initialize
                super(shortText: Default::Short, longText: Default::Name, description: Default::Description,
                      options: [Show.new, Search.new, Set.new, Reset.new] of CommandLine::Option,
                      usage: Default::Usage, examples: [Default::Example])
            end

            def showHelp
                Core::Interface.menu(name: Default::Heading, description: @description, options: @options, examples: @examples)
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

        end
    end
end
