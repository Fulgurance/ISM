module ISM
    module Option
        class Kernel
            class Disable < Change

                def initialize
                    super(  shortText: Default::ShortText,
                            longText: Default::LongText,
                            description: Default::Description,
                            usage: Default::Usage,
                            examples: Default::Examples,
                            enabled: false)
                end

            end
        end
    end
end
