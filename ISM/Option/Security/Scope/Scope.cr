abstract class ISM::Option::Security::Scope < ISM::CommandLine::Option

    def start
        Ism.manageSecurity(option: self)
    rescue failure
        ISM::Error.report(failure)
    end
end
