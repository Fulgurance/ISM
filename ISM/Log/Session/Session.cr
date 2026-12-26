module ISM::Log
    class Session
        getter id : String
        getter path : String
        getter? broken = false
        property notified = false
        @buffers = ["", ""]
        @privateKey = [false, false]
        @outputSize = 0_i64
        @eventSize = 0_i64
        @started = Time.instant
        @mutex = Mutex.new

        def initialize(@id, @path, @info : File, @events : File, @output : File)
        end

        # Open while privileged. Only these descriptors are used after dropping privileges.
        def self.open(root : String, command : String)
            now = Time.utc
            day = now.to_s(Default::Day)
            key = now.to_s(Default::Clock) + "-" + Random::Secure.hex(6)
            directory = Rotation.prepare(root: root, day: day)
            folder = File.join(directory, key)

            Dir.mkdir(path: folder, mode: 0o700)

            info = File.open(filename: File.join(folder, Default::Information), mode: "w", perm: 0o600)

            info.flock_exclusive

            events = File.open(filename: File.join(folder, Default::Events), mode: "w", perm: 0o600)
            path = File.join(folder, Default::Output)
            output = File.open(filename: path, mode: "w", perm: 0o600)

            [info, events, output].each do |file|
                file.close_on_exec = true
                file.sync = true
            end

            info.puts "SESSION\n    started: #{now.to_rfc3339}\n    command: #{command}\n    caller: #{LibC.getuid}"
            new(id: File.join(day, key), path: path, info: info, events: events, output: output)
        rescue failure
            output.try &.close
            events.try &.close
            info.try &.close
            ISM::Error.propagate(failure)
        end

        def self.safe(text : String)
            line = text.scrub.gsub(/[[:cntrl:]]/, " ")

            if Default::Sensitive.matches?(line)
                return Default::Redacted
            end

            line
        rescue failure
            ISM::Error.propagate(failure)
        end

        def event(kind : String, status : String, detail : String, durable = false)
            @mutex.synchronize do
                if @eventSize < Default::MaxEvents || durable
                    record = "EVENT\n    time: #{Time.utc.to_rfc3339(fraction_digits: 3)}\n    type: #{kind}\n    status: #{status}\n    detail: #{Session.safe(text: detail[0, 512])}\n\n"

                    @events.print(record)
                    @eventSize += record.bytesize

                    if durable
                        @events.fsync
                        @output.fsync
                    end
                end
            end
        rescue
            warn
        end

        def warn
            unless @broken
                @broken = true

                STDERR.puts Default::Unavailable
            end
        rescue IO::Error
            nil
        end

        private def line(text : String, channel : Int32, force = false)
            if @privateKey[channel] || Default::KeyStart.matches?(text)
                @privateKey[channel] = !Default::KeyEnd.matches?(text)
                return
            end

            if !force && (@outputSize >= Default::MaxOutput || Default::Screen.matches?(text))
                return
            end

            filtered = Core::Terminal::OutputFilter.new.filter(text: text)
            clean = Session.safe(text: filtered)

            @output.puts(clean)
            @outputSize += clean.bytesize + 1

            if @outputSize >= Default::MaxOutput && @outputSize - clean.bytesize - 1 < Default::MaxOutput
                @output.puts Default::Truncated
            end
        rescue failure
            ISM::Error.propagate(failure)
        end

        # Buffer by line so a credential split over terminal writes is still removed.
        def capture(text : String, channel : Int32)
            @mutex.synchronize do
                text.scrub.each_line(chomp: false) do |part|
                    if @buffers[channel].bytesize + part.bytesize > Default::MaxLine
                        @buffers[channel] = Default::Redacted
                    elsif @buffers[channel] != Default::Redacted
                        @buffers[channel] += part.chomp
                    end

                    if part.ends_with?('\n')
                        line(text: @buffers[channel], channel: channel)
                        @buffers[channel] = ""
                    end
                end
            end
        rescue
            warn
        end

        def commandOutput(text : String)
            @mutex.synchronize do
                text.each_line do |entry|
                    line(text: entry, channel: 1)
                end
            end
        rescue
            warn
        end

        def diagnostic(report : String)
            @mutex.synchronize do
                report.each_line.first(128).each do |entry|
                    line(text: entry[0, Default::MaxLine], channel: 1, force: true)
                end
            end

            event(kind: Default::Report, status: Default::Failed, detail: "", durable: true)
        rescue
            warn
        end

        def finish(code : Int32)
            status = code == 0 ? Default::Completed : Default::Failed

            @buffers.each_with_index do |text, channel|
                unless text.empty?
                    line(text: text, channel: channel)
                end
            end

            event(kind: Default::Session, status: status, detail: code.to_s, durable: true)
            @info.puts "    ended: #{Time.utc.to_rfc3339}\n    durationMs: #{(Time.instant - @started).total_milliseconds.to_i64}\n    exitCode: #{code}"
        rescue
            warn
        ensure
            @output.close
            @events.close
            @info.close
        end
    end
end
