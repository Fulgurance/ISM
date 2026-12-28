class ISM::Option::Tools::ShowCompilationPolicyHistory < ISM::CommandLine::Option

    def initialize
        super(Default::ShortText, Default::LongText, Default::Description,
              usage: Default::Usage, examples: Default::Examples, minimumArguments: 0, multiple: true)
    end

    def start
        Ism.policyHistory(request: ARGV[2]?)
    rescue failure
        ISM::Error.report(failure)
    end

end
