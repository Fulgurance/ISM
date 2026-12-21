module ISM
    module Option
        class Software
            class SetConfiguration < CommandLine::Option
                module Default
                    ShortText = "-stc"
                    LongText = "setconfiguration"
                    Description = "Set a validated value. Omit the value to enter it interactively. Secrets require hidden input."
                    Usage = "#{CommandLine::Default::Name} software [softwarename] setconfiguration [keyword] [value]"
                    Examples = ["#{CommandLine::Default::Name} software Openssh setconfiguration MaxAuthTries 5"]
                end

                def initialize
                    super(Default::ShortText, Default::LongText, Default::Description, usage: Default::Usage,
                          examples: Default::Examples, minimumArguments: 2, multiple: true, subjectFirst: true)
                end

                def start
                    ISM::Software::Configuration::Manager.execute(:set)
                rescue ismFailure
                    ISM::Error.propagate(ismFailure)
                end
            end
        end
    end
end
