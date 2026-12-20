module ISM

    module Option

        class System < CommandLine::Option

            module Default

                ShortText = "-sy"
                LongText = "system"
                Description = "Manage the system."
                Usage = "#{CommandLine::Default::Name} system [command]"
                Examples = Array(String){
                    "#{CommandLine::Default::Name} system component show",
                    "#{CommandLine::Default::Name} system kernel search CONFIG_USB"
                }
                Options = Array(CommandLine::Option){
                    Option::System::Component.new,
                    Option::System::Implementation.new,
                    Option::System::Kernel.new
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
