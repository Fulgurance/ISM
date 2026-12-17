module ISM

    module Option

        class Settings

            class Favourites

                class Remove < CommandLine::Option

                    module Default

                        ShortText = "-r"
                        LongText = "remove"
                        Description = "Remove an installed version from one group or, if omitted, all groups. Use the exact saved name for a missing version. This does not uninstall software."
                        Usage = "#{CommandLine::Default::Name} settings favourites remove [softwarename] [optional group]"
                        Examples = Array(String){
                            "#{CommandLine::Default::Name} settings favourites remove Python",
                            "#{CommandLine::Default::Name} settings favourites remove Python-3.13.0 Development"
                        }

                    end

                    def initialize
                        super(  Default::ShortText,
                                Default::LongText,
                                Default::Description,
                                usage: Default::Usage,
                                examples: Default::Examples,
                                minimumArguments: 1,
                                multiple: true)
                    end

                    def start
                        Ism.changeFavourite(request: ARGV[3], groupName: ARGV[4]?, add: false)
                    rescue exception : ArgumentError | IO::Error
                        Core::Notification.error(message: exception.message.to_s, error: nil)
                        Ism.exitProgram(code: ISM::Core::ExitCode::InvalidArgument)
                    end

                end

            end

        end

    end

end
