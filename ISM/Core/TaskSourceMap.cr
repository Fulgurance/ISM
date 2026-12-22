module ISM

    module Core

        # One map belongs to one installation plan. Only the parent retains source text.
        class TaskSourceMap

            module Default
                TargetDeclaration = /^(\s*class\s+Target)\b/
                CompilerPosition = /^(?:In |Syntax error in )(.+\.cr):(\d+):(\d+)$/
                RuntimePosition = /^(.+\.cr):(\d+):(\d+) in '(.+)'$/
                SourceExtension = ".cr"
                ErrorPrefix = "Error: "
                WarningPrefix = "Warning:"
                Instantiation = "instantiating "
                Installer = "Installer"
                Library = "ISM library"
                Generated = "Generated task"
                Compilation = "compilation error"
                Execution = "execution error"
                Command = "System command failed"
                Caller = "Called from"
                Software = "Software: "
                Source = "Source: "
                Line = "Line: "
                Column = "    Column: "
                Function = "    Function: "
                Reason = "Reason: "
                Arrow = " -> "
                Indent = "    "
                LogName = "task-compilation.log"
                ControlCharacters = /[\x00-\x08\x0b-\x1f\x7f]/
            end

            private struct Installer
                getter start : Int32
                getter path : String
                getter label : String
                getter lines : Array(String)
                getter declaration : Int32?
                getter digits : Int32

                def initialize(@start, @path, @label, @lines, @declaration, @digits)
                end
            end

            private struct Location
                getter kind : String
                getter path : String
                getter line : Int32
                getter column : Int32
                getter function : String
                getter installer : Installer?

                def initialize(@kind, @path, @line, @column, @function, @installer = nil)
                end
            end

            setter taskLines : Array(String)
            @taskLines = Array(String).new
            @installers = Array(Installer).new

            def initialize(@directory : String, @libraryDirectory : String = File.join("/", Path::LibraryDirectory))
                @task = File.join(@directory, "#{Filename::Task}.cr")
            end

            # Rename only the class declaration, keeping comments and source line counts intact.
            # Example: Target12 adds two columns after the original class name.
            def appendInstaller(software : Software::Information, lines : Array(String), index : Int32,
                                firstLine : Int32, output : Array(String))
                declaration = lines.index { |line| line.matches?(Default::TargetDeclaration) }

                lines.each_with_index do |line, offset|
                    if offset == declaration
                        line = line.sub(Default::TargetDeclaration) { |header| header + index.to_s }
                    end

                    output << line
                end

                label = Notification.installationSoftwareLabel(port: software.port, name: software.name,
                                                               version: software.version, passNumber: software.getEnabledPassNumber)
                @installers << Installer.new(firstLine, software.requireFilePath, label, lines, declaration, index.to_s.size)
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            # Translate a generated position only when it falls inside an installer.
            # Example: line 103 of a section starting at 100 is installer line 4.
            private def taskLocation(line : Int32, column : Int32, function : String) : Location
                installer = @installers.find do |entry|
                    line >= entry.start && line < entry.start + entry.lines.size
                end

                if installer.nil?
                    return Location.new(Default::Generated, @task, line, column, function)
                end

                offset = line - installer.start

                if offset == installer.declaration
                    header = installer.lines[offset].match(Default::TargetDeclaration).not_nil!
                    boundary = header[0].size

                    if column > boundary
                        column = Math.max(boundary, column - installer.digits)
                    end
                end

                return Location.new(Default::Installer, installer.path, offset + 1, column, function, installer)
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            # Resolve relative compiler and runtime paths from the task working directory.
            # Example: another project's Software.cr is never classified by basename alone.
            private def location(match : Regex::MatchData) : Location?
                path = File.expand_path(match[1], @directory)
                line = match[2].to_i
                column = match[3].to_i
                function = match[4]? || String.new

                if line < 1 || column < 1
                    return nil
                end

                if path == @task
                    if line > @taskLines.size + 1
                        return nil
                    end

                    return taskLocation(line: line, column: column, function: function)
                end

                if path.starts_with?("#{File.join(@libraryDirectory, "ISM")}/") && path.ends_with?(Default::SourceExtension)
                    return Location.new(Default::Library, path, line, column, function)
                end

                return nil
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            # Use the first ISM frame and identify the installer that called it separately.
            # Example: runMakeCommand can report a failure on behalf of Installer.cr.
            def runtimeReport(frames : Array(String), reason : String, command : Bool) : String
                positions = frames.compact_map do |frame|
                    match = frame.match(Default::RuntimePosition)

                    if match
                        location(match: match)
                    end
                end

                origin = positions.first?

                if origin.nil?
                    return String.new
                end

                installer = positions.find { |position| !position.installer.nil? }
                title = "#{origin.kind} #{Default::Execution}"

                if reason.starts_with?(Software::Default::MissingHeading)
                    title = Software::Default::MissingHeading
                    reason = reason.lchop(title).lstrip
                    origin = installer || origin
                elsif command
                    title = Default::Command
                    origin = installer || origin
                end

                return describe(origin: origin, title: title, reason: reason, installer: installer)
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            # Pair each diagnostic with its own position. Ignore intermediate instantiation frames.
            # Example: a warning followed by a linker failure cannot identify an installer.
            private def compileReports(diagnostics : String) : Array(String)
                reports = Array(String).new
                position = nil
                installer = nil

                diagnostics.each_line do |line|
                    match = line.match(Default::CompilerPosition)

                    if match
                        position = location(match: match)

                        if position && position.installer
                            installer = position
                        end
                    elsif line.starts_with?(Default::WarningPrefix)
                        position = nil
                        installer = nil
                    elsif line.starts_with?(Default::ErrorPrefix)
                        reason = line.lchop(Default::ErrorPrefix)

                        if !reason.starts_with?(Default::Instantiation)
                            if position.nil?
                                return Array(String).new
                            end

                            title = "#{position.kind} #{Default::Compilation}"
                            reports << describe(origin: position, title: title, reason: reason, installer: installer)
                            installer = nil
                        end

                        position = nil
                    end
                end

                return reports
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            # Keep the unmodified Crystal diagnostics, including notes and warnings.
            # Example: if the log cannot be written, still show a concise compiler error.
            def reportCompilation(diagnostics : String, logDirectory : String)
                reports = compileReports(diagnostics: diagnostics)
                Dir.mkdir_p(logDirectory)
                path = File.join(logDirectory, Default::LogName)

                File.tempfile(Default::LogName, nil, dir: logDirectory) do |file|
                    file.print(diagnostics)
                    file.flush
                    File.rename(file.path, path)
                end

                if reports.empty?
                    Notification.taskBuildError(error: diagnostics, path: @task)
                else
                    puts reports.join("\n")
                end

                (reports.empty? ? STDERR : STDOUT).puts InstallationOutput::Default::BuildLogPathPrefix % path.colorize(Colour::Default::Green)
            rescue exception
                Notification.taskBuildError(error: diagnostics, path: @task)
            end

            # Display the cause and call site separately without repeating a direct installer error.
            private def describe(origin : Location, title : String, reason : String, installer : Location?) : String
                return String.build do |text|
                    text << "\n" << Notification.errorHeading(title, installation: true) << "\n\n"
                    entry = installer.try { |position| position.installer }

                    if entry
                        text << Default::Software << entry.label << '\n'
                    end

                    showLocation(text: text, position: origin)

                    if installer && !origin.installer
                        text << '\n' << Default::Caller.colorize(Colour::Default::White) << '\n'
                        showLocation(text: text, position: installer)
                    end

                    text << '\n' << Default::Reason.colorize(Colour::Default::White)
                    text << Notification.colourVersionComparisons(reason, Colour::Default::ErrorDetails) << "\n\n"
                end
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            # Show the snapshot even if a port was updated during compilation.
            private def showLocation(text : IO, position : Location)
                text << Default::Source << position.path.colorize(Colour::Default::Purple) << "\n\n"
                text << Default::Line << position.line.colorize(Colour::Default::Amber)
                text << Default::Column << position.column.colorize(Colour::Default::Amber)

                if !position.function.empty?
                    text << Default::Function << position.function.colorize(Colour::Default::Magenta)
                end

                text << '\n'
                entry = position.installer

                if entry
                    lines = entry.lines
                elsif position.kind == Default::Generated
                    lines = @taskLines
                else
                    lines = readLines(path: position.path)
                end

                if lines && position.line <= lines.size
                    showExcerpt(text: text, position: position, lines: lines)
                end
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            private def readLines(path : String) : Array(String)?
                return File.read_lines(path)
            rescue File::Error
                return nil
            end

            # Show at most two lines on either side. Expand tabs equally in the text and pointer.
            private def showExcerpt(text : IO, position : Location, lines : Array(String))
                first = Math.max(1, position.line - 2)
                last = Math.min(lines.size, position.line + 2)
                width = last.to_s.size
                text << '\n'

                (first..last).each do |number|
                    line = lines[number - 1].gsub(Default::ControlCharacters, " ")
                    source = "#{number.to_s.rjust(width)} | #{line.gsub("\t", Default::Indent)}"

                    if number == position.line
                        text << Default::Arrow.colorize(Colour::Default::Red) << source.colorize(Colour::Default::White) << '\n'
                        prefix = line[0, position.column - 1].gsub("\t", Default::Indent)
                        text << " " * (width + 7 + prefix.size) << "^".colorize(Colour::Default::Red) << '\n'
                    else
                        text << Default::Indent << source.colorize(Colour::Default::DarkGray) << '\n'
                    end
                end
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end
        end
    end
end
