module ISM::Option
    class Storage < CommandLine::Option
        def initialize
            super(shortText: ISM::Option::Storage::Default::Short, longText: ISM::Option::Storage::Default::Name, description: ISM::Option::Storage::Default::Description,
                  options: [Show.new, Plan.new] of CommandLine::Option, usage: ISM::Option::Storage::Default::Usage, examples: [ISM::Option::Storage::Default::ShowUsage, ISM::Option::Storage::Default::Example])
        end

        def showHelp
            Core::Interface.menu(name: ISM::Option::Storage::Default::Heading, description: @description, options: @options, examples: @examples)
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end
    end
end
