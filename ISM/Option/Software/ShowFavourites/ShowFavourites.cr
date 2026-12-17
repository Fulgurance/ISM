module ISM

    module Option

        class Software

            class ShowFavourites < CommandLine::Option

                module Default

                    ShortText = "-sf"
                    LongText = "showfavourites"
                    Description = "List favourites in all groups or in one named group."
                    Usage = "#{CommandLine::Default::Name} software showfavourites [optional group]"
                    Examples = Array(String){
                        "#{CommandLine::Default::Name} software showfavourites",
                        "#{CommandLine::Default::Name} software showfavourites Development"
                    }

                end

                def initialize
                    super(  Default::ShortText,
                            Default::LongText,
                            Default::Description,
                            usage: Default::Usage,
                            examples: Default::Examples,
                            minimumArguments: 0,
                            multiple: true,
                            subjectFirst: false)
                end

                def start
                    Ism.showFavourites(groupName: ARGV[2]?)
                rescue exception : ArgumentError | IO::Error
                    Core::Notification.error(message: exception.message.to_s, error: nil)
                    Ism.exitProgram(code: ISM::Core::ExitCode::InvalidArgument)
                end

            end

        end

    end

end
