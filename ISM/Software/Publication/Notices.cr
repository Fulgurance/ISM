module ISM
    class Software
        module Publication
            alias Paint = Core::Colour::Default

            def self.highlight(text : String)
                text.gsub(Default::Tags) do |_, match|
                    colour = case match[1]
                             when "software" then Paint::Green
                             when "component" then Paint::Magenta
                             when "command" then Paint::Green
                             when "warning" then :light_red
                             else Paint::Amber
                             end

                    match[2].colorize(colour).to_s
                end
            rescue failure
                ISM::Error.propagate(failure)
            end

            private def self.appendCode(result : Array(String), text : String)
                margin = " " * Core::InstallationOutput::Default::ViewSideMargin
                width = Core::Notification.outputTerminalSize.first - margin.size * 2

                if width < 2 || !Colorize.enabled?
                    result << margin + text
                    return
                end

                row = ""

                text.each_grapheme do |cluster|
                    value = cluster.to_s

                    if Core::Terminal.displayWidth(text: row + value) > width
                        result << margin + Core::Terminal.padded(text: row, width: width).colorize(Default::NoticeCode).back(Paint::BuildOutputBackground).to_s
                        row = ""
                    end

                    row += value
                end

                padded = Core::Terminal.padded(text: row, width: width)

                result << margin + padded.colorize(Default::NoticeCode).back(Paint::BuildOutputBackground).to_s
            rescue failure
                ISM::Error.propagate(failure)
            end

            def self.noticeLines(software : Information)
                lines = software.resources[Default::Notices]? || return [] of String
                result = [] of String
                title = ""
                frameTitle = ""
                code = false

                lines.each do |line|
                    if line.matches?(Default::Control)
                        raise ArgumentError.new(Default::Invalid % software.fullName)
                    end

                    if line.starts_with?(Default::Title) && title.empty?
                        title = line.lchop(Default::Title)
                        code = false

                        unless title.size.in?(1..15)
                            raise ArgumentError.new(Default::Invalid % software.fullName)
                        end
                    elsif line.starts_with?(Default::Description) && !title.empty?
                        words = line.lchop(Default::Description).split
                        row = ""
                        label = title

                        words.each do |word|
                            if (row + " " + word).gsub(Default::Tags) { |_, match| match[2] }.size > 58 && !row.empty?
                                result << "    " + label.ljust(16).colorize(Default::NoticeLabel).to_s + highlight(text: row)
                                label = ""
                                row = ""
                            end

                            row = (row + " " + word).strip
                        end

                        if row.empty?
                            raise ArgumentError.new(Default::Invalid % software.fullName)
                        end

                        result << "    " + label.ljust(16).colorize(Default::NoticeLabel).to_s + highlight(text: row)
                        frameTitle = title
                        title = ""
                    elsif line == Default::Code && title.empty? && !result.empty? && !code
                        result << ""
                        code = true
                    elsif code && line.starts_with?("        ") && line.size <= 82
                        if !frameTitle.empty?
                            width = Core::Notification.outputTerminalSize.first - Core::InstallationOutput::Default::ViewSideMargin * 2

                            if width >= 2 && Colorize.enabled?
                                result << Core::InstallationOutput.frameTitle(title: frameTitle, width: width)
                            end

                            frameTitle = ""
                        end

                        appendCode(result: result, text: line[8..])
                    else
                        raise ArgumentError.new(Default::Invalid % software.fullName)
                    end
                end

                if !title.empty? || result.empty? || result.last.empty?
                    raise ArgumentError.new(Default::Invalid % software.fullName)
                end

                result
            rescue failure
                ISM::Error.propagate(failure)
            end

            def self.notices(software)
                shown = false

                software.reject(&.passEnabled).uniq(&.fullVersionName).each do |item|
                    lines = noticeLines(software: item)

                    unless lines.empty?
                        unless shown
                            puts
                            puts Default::Heading.colorize(Paint::Magenta)
                            shown = true
                        end

                        puts
                        puts "  #{item.colouredFullVersionName}"
                        lines.each { |line| puts line }
                    end
                end
            rescue failure
                ISM::Error.propagate(failure)
            end
        end
    end
end
