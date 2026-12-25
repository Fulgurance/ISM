class ISM::Option::Storage
    class Plan < CommandLine::Option
        def initialize
            super(shortText: ISM::Option::Storage::Default::PlanShort, longText: ISM::Option::Storage::Default::Plan, description: ISM::Option::Storage::Default::PlanDescription,
                  usage: ISM::Option::Storage::Default::PlanUsage, examples: [ISM::Option::Storage::Default::Example, ISM::Option::Storage::Default::ExampleHome, ISM::Option::Storage::Default::ExampleCrypt], multiple: true, minimumArguments: 1)
        end

        def start
            ISM::Storage::Registry.plan(args: ARGV[2..])
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end
    end
end
