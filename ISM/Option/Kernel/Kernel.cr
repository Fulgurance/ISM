module ISM
    module Option
        class Kernel < CommandLine::Option

            def initialize
                super(  shortText: Default::ShortText,
                        longText: Default::LongText,
                        description: Default::Description,
                        options: Default::Options,
                        usage: Default::Usage,
                        examples: Default::Examples)
            end

        end
    end
end
