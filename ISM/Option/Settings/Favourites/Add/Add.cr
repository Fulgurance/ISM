module ISM

    module Option

        class Settings

            class Favourites

                class Add < CommandLine::Option

                    module Default

                        ShortText = "-a"
                        LongText = "add"
                        Description = "Keep an installed version during cleanup. Omit the group to use Default. A new group is created on first use."
                        Usage = "#{CommandLine::Default::Name} settings favourites add [softwarename] [optional group]"
                        Examples = Array(String){
                            "#{CommandLine::Default::Name} settings favourites add Python",
                            "#{CommandLine::Default::Name} settings favourites add Python-3.13.0 Development"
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
                        Ism.changeFavourite(request: ARGV[3], groupName: ARGV[4]?, add: true)
                    rescue exception : ArgumentError | IO::Error
                        Core::Notification.error(message: exception.message.to_s, error: nil)
                        Ism.exitProgram(code: ISM::Core::ExitCode::InvalidArgument)
                    end

                end

            end

        end

    end

end
