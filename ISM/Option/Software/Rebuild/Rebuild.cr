module ISM

    module Option

        class Software

            class Rebuild < Install
                module Default
                    RebuildTitle = "Rebuild software"
                    UsageLabel = "Usage"
                    ShortcutLabel = "Shortcut"
                    ExampleLabel = "Example"
                    RebuildShort       = "-r"
                    RebuildName        = "rebuild"
                    RebuildDescription = "Rebuild installed software without changing explicit requests."
                    RebuildUsage       = "ism software rebuild [name] ..."
                    RebuildExample     = "ism software rebuild Firefox"
                end

                def initialize
                    super(shortText: Default::RebuildShort, longText: Default::RebuildName, description: Default::RebuildDescription,
                        usage: Default::RebuildUsage, examples: [Default::RebuildExample])
                end

                def showHelp
                    Core::Interface.title(label: Default::RebuildTitle)
                    puts "\n    #{@description}\n\n"
                    Core::Interface.field(label: Default::UsageLabel, value: @usage.delete("[]"))
                    Core::Interface.field(label: Default::ShortcutLabel, value: @shortText, colour: Core::Colour::Default::Amber)
                    puts
                    Core::Interface.field(label: Default::ExampleLabel, value: @examples.first)
                    puts
                rescue ismFailure
                    ISM::Error.propagate(ismFailure)
                end

                def start
                    install(temporary: false, withoutCheckpoint: true)
                rescue ismFailure
                    ISM::Error.propagate(ismFailure)
                end
            end

        end

    end

end
