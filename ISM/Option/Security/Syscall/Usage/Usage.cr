class ISM::Option::Security::Syscall::Usage < ISM::CommandLine::Option

    def initialize
        super(Default::ShortText, Default::LongText, Default::Description,
              usage: Default::Usage, examples: Default::Examples, minimumArguments: 1, multiple: false)
    end

    def start
        ISM::Core::SystemCalls.usage(query: ARGV[3])
    rescue failure
        ISM::Error.report(failure)
    end

end
