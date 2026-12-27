class ISM::Option::Security::Reset < ISM::CommandLine::Option
    def initialize
        super(Default::ShortText, Default::LongText, Default::Description,
              usage: Default::Usage, examples: Default::Examples, minimumArguments: 1, multiple: true)
    end

    def start
        Ism.manageSecurity(option: self)
    rescue failure
        ISM::Error.report(failure)
    end
end
