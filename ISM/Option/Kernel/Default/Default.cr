module ISM
    module Option
        class Kernel
            module Default

                ShortText = "-k"
                LongText = "kernel"
                Description = "Manage the selected kernel configuration."
                Usage = "#{CommandLine::Default::Name} kernel [command]"
                Examples = Array(String){
                    "#{CommandLine::Default::Name} kernel search CONFIG_USB",
                    "#{CommandLine::Default::Name} kernel enable CONFIG_BTRFS_FS"
                }
                Options = Array(CommandLine::Option){
                    Kernel::Enable.new,
                    Kernel::Disable.new,
                    Kernel::Search.new
                }
            end
        end
    end
end
