module ISM
    class CommandLine
        class Option
            module Default
                Menus = {"help" => "ISM commands", "system" => "System settings", "chroot" => "Chroot settings", "port" => "Ports"}

                Padding = "  "
                Indent = "    "
                Usage = "Usage"
                Example = "Example"
                Examples = "Examples"
                Commands = "Commands:"
                UnknownArgument = "Unknown argument %s"
                SubjectHeading = "%s  /  %s"
                SubjectWidth = 38
                Placeholder = /\[[^\]]+\]/

            end
        end
    end
end
