module ISM

    class CommandLine

        class Option

            module Default

                Menus = {"help" => "ISM commands", "host" => "Host settings", "target" => "Target settings", "port" => "Ports"}

                Padding = "  "
                Indent = "    "
                Shortcut = "Shortcut"
                Tokens = /\[[^\]]+\]|"[^"]*"|'[^']*'|\S+/
                ExampleName = /\A(@[^: ]+):([^ ]+)\z/
                Usage = "Usage"
                Example = "Example"
                Examples = "Examples"
                Commands = "Commands:"
                UnknownArgument = "Unknown argument %s"
                SubjectHeading = "%s  /  %s"
                SubjectWidth = 38
                Placeholder = /\[[^\]]+\]|<[^>]+>/

            end
        end
    end
end
