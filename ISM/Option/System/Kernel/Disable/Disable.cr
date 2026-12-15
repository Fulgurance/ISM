module ISM

    module Option

        class System

            class Kernel

                class Disable < Change

                    module Default

                        ShortText = "-d"
                        LongText = "disable"
                        Description = "Disable a Boolean or tristate kernel option if software requirements allow it."
                        Usage = "#{CommandLine::Default::Name} system kernel disable [kerneloption]"
                        Examples = Array(String){"#{CommandLine::Default::Name} system kernel disable CONFIG_BTRFS_FS"}

                    end

                    def initialize
                        super(  Default::ShortText,
                                Default::LongText,
                                Default::Description,
                                usage: Default::Usage,
                                examples: Default::Examples,
                                enabled: false)
                    end

                end

            end

        end

    end

end
