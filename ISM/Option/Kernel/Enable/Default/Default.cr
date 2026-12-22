module ISM
    module Option
        class Kernel
            class Enable
                module Default

                    ShortText = "-e"
                    LongText = "enable"
                    Description = "Enable a kernel option or set its value while preserving software requirements."
                    Usage = "#{CommandLine::Default::Name} kernel enable [kerneloption]"
                    Examples = Array(String){
                        "#{CommandLine::Default::Name} kernel enable CONFIG_BTRFS_FS",
                        "#{CommandLine::Default::Name} kernel enable CONFIG_USB_SUPPORT",
                        "#{CommandLine::Default::Name} kernel enable CONFIG_LOCALVERSION"
                    }

                end
            end
        end
    end
end
