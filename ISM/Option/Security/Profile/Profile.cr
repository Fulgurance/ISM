class ISM::Option::Security::Profile < ISM::CommandLine::Option
    def initialize
        super(Default::ShortText, Default::LongText, Default::Description, Default::Options,
              usage: Default::Usage, examples: Default::Examples, minimumArguments: 0, multiple: false)
    end
end
