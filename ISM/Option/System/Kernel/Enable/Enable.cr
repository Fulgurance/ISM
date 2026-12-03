module ISM

    module Option

        class System

            class Kernel

                class Enable < Change

                    module Default

                        ShortText = "-e"
                        LongText = "enable"
                        Description = "Enable a kernel option or set its value"
                        Usage = "Usage: #{CommandLine::Default::Name} system kernel #{LongText} KERNEL_OPTION"

                    end

                    def initialize
                        super(shortText: Default::ShortText, longText: Default::LongText, description: Default::Description,
                              usage: Default::Usage, enabled: true)
                    end

                end

            end

        end

    end

end
