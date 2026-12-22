module ISM
    module Option
        class Settings
            module Default

                ShortText = "-se"
                LongText = "settings"
                Description = "Configure ISM settings."
                Usage = "#{CommandLine::Default::Name} settings [command]"
                Examples = Array(String){
                    "#{CommandLine::Default::Name} settings show",
                    "#{CommandLine::Default::Name} settings system setmakeoptions -j8",
                    "#{CommandLine::Default::Name} settings chroot setname \"My Linux\""
                }
                Options = Array(CommandLine::Option){
                    Settings::Show.new,
                    Settings::SetRootPath.new,
                    Settings::System.new,
                    Settings::Chroot.new
                }

            end
        end
    end
end
