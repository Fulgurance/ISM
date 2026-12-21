module ISM
    module Option
        class Software
            class ShowConfiguration < CommandLine::Option
                module Default
                    ShortText = "-shc"
                    LongText = "showconfiguration"
                    Description = "Display settings for the installed software."
                    Usage = "#{CommandLine::Default::Name} software [softwarename] showconfiguration"
                    Examples = ["#{CommandLine::Default::Name} software Openssh showconfiguration"]
                end

                def initialize
                    super(Default::ShortText, Default::LongText, Default::Description, usage: Default::Usage,
                          examples: Default::Examples, minimumArguments: 1, multiple: false, subjectFirst: true)
                end

                def start
                    ISM::Software::Configuration::Manager.execute(:show)
                rescue ismFailure
                    ISM::Error.propagate(ismFailure)
                end
            end
        end
    end
end
