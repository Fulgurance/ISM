module ISM

    module Option

        class Version < CommandLine::Option

            module Default

                ShortText = "-v"
                LongText = "version"
                Description = "Show and manage the #{CommandLine::Default::Name} version."
                Usage = "#{CommandLine::Default::Name} version [command]"
                Examples = Array(String){"#{CommandLine::Default::Name} version show"}
                Options = [ Option::Version::Show.new,
                            Option::Version::Switch.new]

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
