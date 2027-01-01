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
                    "#{CommandLine::Default::Name} settings host setbuildjobs 8",
                    "#{CommandLine::Default::Name} settings target setname \"My Linux\""
                }
                Options = Array(CommandLine::Option){
                    Settings::Show.new,
                    Settings::SetTargetPath.new,
                    Settings::SetRecoveryPath.new,
                    Settings::Host.new,
                    Settings::Target.new
                }

            end
        end
    end
end
