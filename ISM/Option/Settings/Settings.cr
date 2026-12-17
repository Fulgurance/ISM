module ISM

    module Option

        class Settings < CommandLine::Option

            module Default

                ShortText = "-se"
                LongText = "settings"
                Description = "Configure #{CommandLine::Default::Name} settings."
                Usage = "#{CommandLine::Default::Name} settings [command]"
                Examples = Array(String){
                    "#{CommandLine::Default::Name} settings show",
                    "#{CommandLine::Default::Name} settings system setmakeoptions -j8",
                    "#{CommandLine::Default::Name} settings chroot setname \"My Linux\""
                }
                Options = Array(CommandLine::Option){
                    Settings::Show.new,
                    Settings::SetRootPath.new,
                    Settings::Favourites.new,
                    Settings::System.new,
                    Settings::Chroot.new
                }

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
