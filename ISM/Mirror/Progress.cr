class ISM::Mirror

    class Progress

        alias Paint = Core::Colour::Default
        property rows = [] of String
        property background = false
        property waiting = false
        property building = ""
        property finished : Time::Instant?
        property ready = 0
        property total = 0
        property titles = {} of String => String
        @last = Time.instant - 1.second
        @drawn = 0

        private def field(label, value)
            "    #{label.ljust(16).colorize(Paint::White)}#{value}"
        rescue failure
            ISM::Error.propagate(failure)
        end

        def update(job, stage, bytes, started, initial, method = "")
            now = Time.instant

            if stage == "Downloading" && now - @last < 250.milliseconds
                return
            end

            @last = now
            mode = background ? Default::Background : Default::Complete
            size = job.archive.size
            ticks = (bytes.to_f / size * 30).round.to_i.clamp(0, 30)
            bar = Core::Terminal.supportsUnicode ? "━" * ticks + "─" * (30 - ticks) : "#" * ticks + "-" * (30 - ticks)
            speed = (bytes - initial) / (now - started).total_seconds.clamp(0.001, Float64::MAX)
            title = titles.fetch(job.name, job.name.colorize(Paint::Green).to_s)
            if Core::Terminal.displayWidth(text: title.gsub(/\e\[[0-9;]*m/, "")) > 54
                title = Core::Terminal.fit(text: job.name, width: 54).colorize(Paint::Green).to_s
            end

            unit = size < 1_000_000 ? 1000 : 1_000_000
            suffix = unit == 1000 ? "kB" : "MB"
            amount = "#{(bytes.to_f / unit).round(2)} / #{(size.to_f / unit).round(2)} #{suffix}"
            last = if !method.empty?
                       field(label: "Protection", value: (method == Policy::SealedSource ? "fs-verity + SHA-512" : "SHA-512").colorize(Paint::Green))
                   elsif speed > 0 && bytes < size
                       field(label: "Speed", value: "#{("%.2f" % (speed / unit))} #{suffix}/s     Remaining  ~#{((size - bytes) / speed).ceil.to_i64} s".colorize(Paint::Count))
                   else
                       ""
                   end
            @rows = ["  #{"Source preparation".colorize(Paint::Purple)}", "",
                field(label: "Mode", value: "#{mode.colorize(Paint::Green)}     #{"Ready".colorize(Paint::White)}  #{"#{ready} / #{total}".colorize(Paint::Count)}"),
                field(label: "Archive", value: title),
                field(label: "Status", value: stage.colorize(method.empty? ? Paint::Amber : Paint::Green)),
                field(label: "Progress", value: "#{bar.colorize(Paint::Green)}  #{amount.colorize(Paint::Count)}"), last]

            if ready == total
                @finished = now
            end

            if !background || waiting
                draw
            end
        rescue failure
            ISM::Error.propagate(failure)
        end

        def visible
            if (done = finished) && Time.instant - done > 2.seconds
                return [] of String
            end

            if !building.empty? && Core::Terminal.displayWidth(text: building.gsub(/\e\[[0-9;]*m/, "")) <= 54
                return ["  #{"Installation".colorize(Paint::Purple)}", "", field(label: "Building", value: building), ""] + rows
            end

            rows
        rescue failure
            ISM::Error.propagate(failure)
        end

        def clear
            if @drawn > 0
                STDOUT.print("\r\e[#{@drawn}A\e[J")
                STDOUT.flush
                @drawn = 0
            end
        rescue failure
            ISM::Error.propagate(failure)
        end

        def draw
            unless Core::Terminal.supportsAnimation
                return
            end

            columns, height = Core::Notification.outputTerminalSize

            clear

            if columns >= 76 && height > rows.size
                rows.each do |line|
                    STDOUT.puts line
                end

                @drawn = rows.size
                STDOUT.flush
            end
        rescue failure
            ISM::Error.propagate(failure)
        end
    end
end
