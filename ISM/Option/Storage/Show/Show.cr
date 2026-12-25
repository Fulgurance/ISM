class ISM::Option::Storage
    class Show < CommandLine::Option
        def initialize
            super(shortText: ISM::Option::Storage::Default::ShowShort, longText: ISM::Option::Storage::Default::Show, description: ISM::Option::Storage::Default::ShowDescription,
                  usage: ISM::Option::Storage::Default::ShowUsage, examples: [ISM::Option::Storage::Default::ShowUsage], multiple: true, minimumArguments: 0)
        end

        def start
            ISM::Storage::View.show(path: ARGV[2]?)
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end
    end
end
