module ISM
    module Option
        class Help < CommandLine::Option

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
