module ISM::Core::Display
    alias Paint = ISM::Core::Colour::Default
    alias Terminal = ISM::Core::Terminal

    def self.heading(text : String)
        puts
        puts "  #{text.colorize(Paint::Green)}"
        puts
    rescue ismFailure
        ISM::Error.propagate(ismFailure)
    end

    def self.safe(text : String) : String
        text.each_char.any?(&.control?) ? text.inspect[1...-1] : text
    rescue ismFailure
        ISM::Error.propagate(ismFailure)
    end

    # Reserve the left margin, a spare terminal cell and two spaces between columns.
    def self.widths(*preferred : Int32)
        sizes = preferred.to_a
        available = Math.max(sizes.size * 4, ISM::Core::Notification.outputTerminalSize.first - 3 - 2 * (sizes.size - 1))
        sizes.map! { |size| Math.min(size, available) }
        while sizes.sum > available
            sizes[sizes.index(sizes.max).not_nil!] -= 1
        end
        sizes
    rescue ismFailure
        ISM::Error.propagate(ismFailure)
    end

    def self.wrap(text : String, width : Int32)
        if Terminal.displayWidth(text: text) <= width
            return [text]
        end
        lines = [""]
        used = 0

        text.each_grapheme do |cluster|
            part = cluster.to_s
            size = Terminal.displayWidth(text: part)

            if used + size > width
                lines << ""
                used = 0
            end
            lines[-1] += part
            used += size
        end
        lines
    rescue ismFailure
        ISM::Error.propagate(ismFailure)
    end

    # Apply colour after measuring the visible text, including double-width characters.
    def self.row(widths, values, colours)
        cells = widths.map_with_index { |width, i| wrap(safe(values[i].to_s), width) }

        cells.max_of(&.size).times do |line|
            print "  "
            cells.each_with_index do |cell, i|
                value = cell[line]? || ""
                print value.colorize(colours[i])
                if i == cells.size - 1
                    break
                end
                print " " * (widths[i] + 2 - Terminal.displayWidth(text: value))
            end
            puts
        end
    rescue ismFailure
        ISM::Error.propagate(ismFailure)
    end

    def self.field(label, value, colour)
        row(widths(15, 60), {"#{label}:", value.to_s}, {Paint::White, colour})
    rescue ismFailure
        ISM::Error.propagate(ismFailure)
    end

    def self.kernelValue(catalog, name, values)
        unless values
            return {"unavailable", Paint::DarkGray}
        end
        value = values[name]?

        if !value && !catalog.transitional?(name: name) && catalog.booleanOrTristate?(name: name)
            value = "n"
        end
        colour = case value
                 when "y" then Paint::Green
                 when "m" then Paint::Amber
                 when "n", nil then Paint::DarkGray
                 else Paint::Lavender
                 end
        {value || "not set", colour}
    rescue ismFailure
        ISM::Error.propagate(ismFailure)
    end

    def self.confirm(question : String)
        puts
        print "  ", " #{question} ".colorize(Paint::WarningForeground).back(Paint::WarningBackground),
              "  ", ISM::CommandLine::Default::YesReplyOption.colorize(Paint::Green),
              " / ".colorize(Paint::DarkGray), ISM::CommandLine::Default::NoReplyOption.colorize(Paint::Red), " "
        STDOUT.flush
    rescue ismFailure
        ISM::Error.propagate(ismFailure)
    end
end
