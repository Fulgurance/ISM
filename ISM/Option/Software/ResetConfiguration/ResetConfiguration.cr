module ISM
    module Option
        class Software
            class ResetConfiguration < CommandLine::Option

                def initialize
                    super(Default::ShortText, Default::LongText, Default::Description, usage: Default::Usage,
                          examples: Default::Examples, minimumArguments: 2, multiple: false, subjectFirst: true)
                end

                def start
                    ISM::Software::Configuration::Manager.execute(:reset)
                rescue ismFailure
                    ISM::Error.propagate(ismFailure)
                end
            end
        end
    end
end
