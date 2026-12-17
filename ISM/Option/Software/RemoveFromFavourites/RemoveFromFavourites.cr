module ISM

    module Option

        class Software

            class RemoveFromFavourites < CommandLine::Option

                module Default

                    ShortText = "-rff"
                    LongText = "removefromfavourites"
                    Description = "Remove an installed version from one group or, if omitted, all groups. Use the exact saved name for a missing version. This does not uninstall software."
                    Usage = "#{CommandLine::Default::Name} software [softwarename] removefromfavourites [optional group]"
                    Examples = Array(String){
                        "#{CommandLine::Default::Name} software Python removefromfavourites",
                        "#{CommandLine::Default::Name} software Python-3.13.0 removefromfavourites Development"
                    }

                end

                def initialize
                    super(  Default::ShortText,
                            Default::LongText,
                            Default::Description,
                            usage: Default::Usage,
                            examples: Default::Examples,
                            minimumArguments: 1,
                            multiple: true,
                            subjectFirst: true)
                end

                def start
                    Ism.changeFavourite(request: ARGV[1], groupName: ARGV[3]?, add: false)
                rescue exception : ArgumentError | IO::Error
                    Core::Notification.error(message: exception.message.to_s, error: nil)
                    Ism.exitProgram(code: ISM::Core::ExitCode::InvalidArgument)
                end

            end

        end

    end

end
