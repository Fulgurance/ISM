class ISM::Option::Security::Syscall::Show < ISM::CommandLine::Option

    def initialize
        super(Default::ShortText, Default::LongText, Default::Description,
              usage: Default::Usage, examples: Default::Examples, minimumArguments: 1, multiple: false)
    end

    def start
        ISM::Core::SystemCalls.show(query: ARGV[3])
    rescue failure
        ISM::Error.report(failure)
    end

end
