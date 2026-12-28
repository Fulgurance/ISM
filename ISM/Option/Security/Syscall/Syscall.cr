class ISM::Option::Security::Syscall < ISM::CommandLine::Option

    def initialize
        super(Default::ShortText, Default::LongText, Default::Description, Default::Options,
              usage: Default::Usage, examples: Default::Examples, minimumArguments: 0, multiple: false)
    end

end
