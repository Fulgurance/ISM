abstract class ISM::Option::Security::Change < ISM::CommandLine::Option

    def start
        Ism.manageSecurity(option: self)
    rescue failure
        ISM::Error.report(failure)
    end
end
