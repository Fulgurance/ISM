module ISM

    module Option

        class Software

            class InstallWithoutCheckpoint < Install

                module Default

                    ShortText = "-iwc"
                    LongText = "installwithoutcheckpoint"
                    Description = "Start requested builds from scratch. Dependencies can resume. Save new checkpoints and record explicit requests in the plan."
                    Usage = "#{CommandLine::Default::Name} software installwithoutcheckpoint [softwarename] ..."
                    Examples = Array(String){
                        "#{CommandLine::Default::Name} software installwithoutcheckpoint Python",
                        "#{CommandLine::Default::Name} software installwithoutcheckpoint Python Firefox"
                    }

                end

                def initialize
                    super(  Default::ShortText,
                            Default::LongText,
                            Default::Description,
                            usage: Default::Usage,
                            examples: Default::Examples)
                end

                def start
                    install(temporary: false, withoutCheckpoint: true)
                rescue ismFailure
                    ISM::Error.propagate(ismFailure)
                end

            end

        end

    end

end
