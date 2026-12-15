module ISM

    module Option

        class System

            class Kernel

                class Enable < Change

                    module Default

                        ShortText = "-e"
                        LongText = "enable"
                        Description = "Enable a kernel option or set its value while preserving software requirements."
                        Usage = "#{CommandLine::Default::Name} system kernel enable [kerneloption]"
                        Examples = Array(String){
                            "#{CommandLine::Default::Name} system kernel enable CONFIG_BTRFS_FS",
                            "#{CommandLine::Default::Name} system kernel enable CONFIG_USB_SUPPORT",
                            "#{CommandLine::Default::Name} system kernel enable CONFIG_LOCALVERSION"
                        }

                    end

                    def initialize
                        super(  Default::ShortText,
                                Default::LongText,
                                Default::Description,
                                usage: Default::Usage,
                                examples: Default::Examples,
                                enabled: true)
                    end

                end

            end

        end

    end

end
