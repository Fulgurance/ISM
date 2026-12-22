module ISM
    module Option
        class Kernel
            class Enable < Change

                def initialize
                    super(  shortText: Default::ShortText,
                            longText: Default::LongText,
                            description: Default::Description,
                            usage: Default::Usage,
                            examples: Default::Examples,
                            enabled: true)
                end

            end
        end
    end
end
