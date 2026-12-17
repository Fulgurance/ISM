module ISM

    module Option

        class Settings

            class Favourites

                class Show < CommandLine::Option

                    module Default

                        ShortText = "-s"
                        LongText = "show"
                        Description = "List favourite software in all groups."
                        Usage = "#{CommandLine::Default::Name} settings favourites show"
                        Examples = Array(String){"#{CommandLine::Default::Name} settings favourites show"}

                    end

                    def initialize
                        super(  Default::ShortText,
                                Default::LongText,
                                Default::Description,
                                usage: Default::Usage,
                                examples: Default::Examples,
                                minimumArguments: 0,
                                multiple: false)
                    end

                    def start
                        Ism.showFavourites(groupName: nil)
                    rescue exception : ArgumentError | IO::Error
                        Core::Notification.error(message: exception.message.to_s, error: nil)
                        Ism.exitProgram(code: ISM::Core::ExitCode::InvalidArgument)
                    end

                end

            end

        end

    end

end
