module ISM
    module Option
        class Software
            class EditConfiguration < CommandLine::Option
                module Default
                    ShortText = "-edc"
                    LongText = "editconfiguration"
                    Description = "Edit multiple settings interactively and review them before saving."
                    Usage = "#{CommandLine::Default::Name} software [softwarename] editconfiguration"
                    Examples = ["#{CommandLine::Default::Name} software Openssh editconfiguration"]
                end

                def initialize
                    super(Default::ShortText, Default::LongText, Default::Description, usage: Default::Usage,
                          examples: Default::Examples, minimumArguments: 1, multiple: false, subjectFirst: true)
                end

                def start
                    ISM::Software::Configuration::Manager.execute(:edit)
                rescue ismFailure
                    ISM::Error.propagate(ismFailure)
                end
            end
        end
    end
end
