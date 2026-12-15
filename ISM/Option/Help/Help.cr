module ISM

    module Option

        class Help < CommandLine::Option

            module Default

                ShortText = "-h"
                LongText = "help"
                Description = "Show available commands or read the help for a specific command."
                Usage = "#{CommandLine::Default::Name} help [command] ..."
                Examples = Array(String){
                    "#{CommandLine::Default::Name} help",
                    "#{CommandLine::Default::Name} help software install",
                    "#{CommandLine::Default::Name} help settings system setname"
                }

            end

            def initialize(options : Array(CommandLine::Option))
                super(  Default::ShortText,
                        Default::LongText,
                        Default::Description,
                        options,
                        usage: Default::Usage,
                        examples: Default::Examples)
            end

        end

    end

end
