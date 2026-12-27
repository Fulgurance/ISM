class ISM::Option::Security::Set < ISM::CommandLine::Option
    def initialize
        super(Default::ShortText, Default::LongText, Default::Description,
              usage: Default::Usage, examples: Default::Examples, minimumArguments: 3, multiple: false)
    end

    def start
        Ism.manageSecurity(option: self)
    rescue failure
        ISM::Error.report(failure)
    end
end
