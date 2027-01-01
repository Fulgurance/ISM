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

                alias Paint = Colour::Default
                alias UI = Core::Interface

                private def columns : Int32
                    return Notification.outputTerminalSize.first
                rescue ismFailure
                    ISM::Error.propagate(ismFailure)
                end

                def heading(label : String, detail = "", count = "")
                    line = "  " + label.colorize(Paint::Lavender).to_s

                    { {detail, Paint::Purple}, {count, Paint::Amber} }.each do |value, colour|
                        if value.empty?
                            next
                        end

                        safe = printable(value: value)

                        if UI.size(text: line) + 4 + UI.size(text: safe) <= UI.width
                            line += "    " + safe.colorize(colour).to_s
                        else
                            puts line

                            parts = Display.wrap(text: safe, width: UI.width - 4)

                            parts.each_with_index do |part, index|
                                line = UI::Default::Margin + part.colorize(colour).to_s

                                if index < parts.size - 1
                                    puts line
                                end
                            end
                        end
                    end

                    puts line
                rescue failure
                    ISM::Error.propagate(failure)
                end

                def summary(software, versions : Array(String))
                                    status = Default::Absent
                    colour = Default::Inactive

                    unless versions.empty?
                        status = Default::Installed
                        colour = Paint::Green

                        unless versions == [software.version]
                            status += " " + versions.join(", ")
                        end
                    end

                    title(software: software, status: printable(value: status), colour: colour)
                    UI.paragraph(text: software.description)
                rescue failure
                    ISM::Error.propagate(failure)
                end

                def title(software : ISM::Software::Information, status = "", colour = Paint::Green)
                    port = printable(value: ISM::Port.displayName(name: software.port))
                    name = printable(value: software.name)
                    version = printable(value: software.version)
                    content = UI.width - 4
                    line = ""

                    { {port, Paint::PortName}, {":", Paint::White}, {name, Paint::Green}, {" /", Paint::White}, {version, Paint::SoftwareVersion}, {"/", Paint::White} }.each do |part, paint|
                        Display.wrap(text: part, width: content).each do |chunk|
                            if UI.size(text: line) + UI.size(text: chunk) > content
                                puts "  " + line

                                line = ""
                            end

                            line += chunk.colorize(paint).to_s
                        end
                    end

                    gap = content - UI.size(text: line) - UI.size(text: status)

                    if status.empty?
                        puts "  " + line
                    elsif gap >= UI::Default::ColumnGap
                        puts "  " + line + " " * gap + status.colorize(colour).to_s
                    else
                        puts "  " + line

                        Display.wrap(text: status, width: content).each do |part|
                            puts " " * (UI.width - 2 - UI.size(text: part)) + part.colorize(colour).to_s
                        end
                    end
                rescue failure
                    ISM::Error.propagate(failure)
                end
            end
        end
    end
end
