module ISM

    module Option

        class Tools < CommandLine::Option

            module Default

                ShortText = "-t"
                LongText = "tools"
                Description = "Development tools for #{CommandLine::Default::Name}."
                Usage = "#{CommandLine::Default::Name} tools"
                Examples = Array(String){"#{CommandLine::Default::Name} tools"}
                Options = Array(CommandLine::Option){Tools::CompileDependencies.new}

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
