module ISM

    module Option

        class Help

            module Default

                ShortText = "-h"
                LongText = "help"
                Description = "Show available commands or read the help for a specific command."
                Usage = "#{CommandLine::Default::Name} help [command] ..."
                Examples = Array(String){
                    "#{CommandLine::Default::Name} help",
                    "#{CommandLine::Default::Name} help software install",
                    "#{CommandLine::Default::Name} help settings host setname"
                }

            end
        end
    end
end
