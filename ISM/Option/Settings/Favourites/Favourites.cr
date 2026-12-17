module ISM

    module Option

        class Settings

            class Favourites < CommandLine::Option

                module Default

                    ShortText = "-f"
                    LongText = "favourites"
                    Description = "Manage favourite software and groups."
                    Usage = "#{CommandLine::Default::Name} settings favourites [command]"
                    Examples = Array(String){"#{CommandLine::Default::Name} settings favourites show"}
                    Options = [ Settings::Favourites::Show.new,
                                Settings::Favourites::ShowGroup.new,
                                Settings::Favourites::Add.new,
                                Settings::Favourites::Remove.new]

                end

                def initialize
                    super(  Default::ShortText,
                            Default::LongText,
                            Default::Description,
                            Default::Options,
                            usage: Default::Usage,
                            examples: Default::Examples)
                end

            end

        end

    end

end
