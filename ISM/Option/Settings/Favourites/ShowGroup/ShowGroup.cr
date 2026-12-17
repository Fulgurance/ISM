module ISM

    module Option

        class Settings

            class Favourites

                class ShowGroup < CommandLine::Option

                    module Default

                        ShortText = "-sg"
                        LongText = "showGroup"
                        Description = "List favourite groups or show the software in a named group."
                        Usage = "#{CommandLine::Default::Name} settings favourites showGroup [optional group]"
                        Examples = Array(String){"#{CommandLine::Default::Name} settings favourites showGroup Development"}

                    end

                    def initialize
                        super(  Default::ShortText,
                                Default::LongText,
                                Default::Description,
                                usage: Default::Usage,
                                examples: Default::Examples,
                                minimumArguments: 0,
                                multiple: true)
                    end

                    def start
                        Ism.showFavouriteGroup(groupName: ARGV[3]?)
                    rescue exception : ArgumentError | IO::Error
                        Core::Notification.error(message: exception.message.to_s, error: nil)
                        Ism.exitProgram(code: ISM::Core::ExitCode::InvalidArgument)
                    end

                end

            end

        end

    end

end
