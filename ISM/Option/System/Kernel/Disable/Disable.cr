module ISM

    module Option

        class System

            class Kernel

                class Disable < Change

                    module Default

                        ShortText = "-d"
                        LongText = "disable"
                        Description = "Disable a Boolean or tristate kernel option if requirements allow it"
                        Usage = "Usage: #{CommandLine::Default::Name} system kernel #{LongText} KERNEL_OPTION"

                    end

                    def initialize
                        super(shortText: Default::ShortText, longText: Default::LongText, description: Default::Description,
                              usage: Default::Usage, enabled: false)
                    end

                end

            end

        end

    end

end
