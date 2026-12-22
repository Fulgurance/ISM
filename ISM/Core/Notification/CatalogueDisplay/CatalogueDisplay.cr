module ISM
    module Core
        module Notification
            module CatalogueDisplay
                extend self

                # Keep terminal control characters in metadata visible as escaped text.
                private def printable(value : String) : String
                    if CatalogueDisplay::Default::Control.matches?(value)
                        return value.inspect
                    end

                    return value
                rescue ismFailure
                    ISM::Error.propagate(ismFailure)
                end

                private def columns : Int32
                    return Notification.outputTerminalSize.first
                rescue ismFailure
                    ISM::Error.propagate(ismFailure)
                end

                def title(software : ISM::Software::Information)
                    port = printable(value: ISM::Port.displayName(name: software.port))
                    name = printable(value: software.name)
                    version = printable(value: software.version)
                    label = "#{port}:#{name} /#{version}/"

                    if Interface.size(text: label) + Interface::Default::ColumnGap <= Interface.width
                        puts "  #{port.colorize(Colour::Default::PortName)}:#{name.colorize(Colour::Default::Green)} /#{version.colorize(Colour::Default::SoftwareVersion)}/"
                    else
                        Interface.paragraph(text: label)
                    end
                rescue ismFailure
                    ISM::Error.propagate(ismFailure)
                end
            end
        end
    end
end
