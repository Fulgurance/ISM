module ISM

    module Option

        class Settings

            class Target < CommandLine::Option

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
end
