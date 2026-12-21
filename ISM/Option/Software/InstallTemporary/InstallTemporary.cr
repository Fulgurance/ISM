module ISM

    module Option

        class Software

            class InstallTemporary < Install

                module Default

                    ShortText = "-it"
                    LongText = "installtemporary"
                    Description = "Install without retaining a new request. Plan cleanup may remove unused software."
                    Usage = "#{CommandLine::Default::Name} software installtemporary [softwarename] ..."
                    Examples = Array(String){
                        "#{CommandLine::Default::Name} software installtemporary Python",
                        "#{CommandLine::Default::Name} software installtemporary Python Firefox"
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
                    install(temporary: true)
                rescue ismFailure
                    ISM::Error.propagate(ismFailure)
                end

            end

        end

    end

end
