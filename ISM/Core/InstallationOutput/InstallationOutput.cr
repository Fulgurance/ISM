module ISM
    module Core
        class InstallationOutput

            property sourceProgress : ISM::Mirror::Progress?
            property failureReminder : Proc(Int32, Array(String), String)?
            @localPatches = Array(String).new

            # Streams an installation into per-software logs and a bounded terminal view.
            # Example: each build adds its latest ten lines to the view while retaining the full log.
            def initialize(@token : String, @logPaths : Array(String), @terminal : Bool = Terminal.supportsAnimation,
                           @traceReport : Proc(Array(String), String, Bool, String)? = nil)
                @index = -1
                @log = nil
                @showingStageOutput = false
                @installerCommandOwnsPane = false
                @rowsDrawn = 0
                @lastDraw = nil
                @viewSize = {0, 0}
                @stageViewDirty = false
                @recentLines = Deque(String).new
                @event = nil
                @partialLine = ""
                @firstStageLine = false
                @showingNotification = false
                @kernelSymbols = Array(String).new
            end

            @log : File?
            @lastDraw : Time::Instant?
            @event : String?
            @kernelCalculation : KernelCalculationOutput?

            class_property taskToken : String? = nil

            @plainOutput = Terminal::OutputFilter.new
            @logOutput = Terminal::OutputFilter.new(preserveStyles: true)
            @traceData = IO::Memory.new
            @loggingReport = false

            # Send source frames separately from command output, even for long paths.
            # Example: a newline in an exception cannot become a new stack frame.
            def self.sendTaskTrace(frames : Array(String), reason : String, command : Bool = false)
                token = @@taskToken

                if token.nil?
                    return
                end

                data = ([command.to_s, frames.size.to_s] + frames + [reason]).join("\n").to_slice
                offset = 0

                while offset < data.size
                    length = Math.min(Default::TraceChunkSize, data.size - offset)
                    signal(token: token, event: "#{Default::TracePart}#{data[offset, length].hexstring}")
                    offset += length
                end

                signal(token: token, event: Default::TraceEnd)
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            # Retain the original trace and a single rendered summary in the software log.
            private def displayTaskTrace
                report = @traceReport
                fields = String.new(@traceData.to_s.hexbytes).split('\n')
                boundary = fields[1].to_i + 2
                frames = fields[2...boundary]
                reason = fields[boundary..].join("\n")
                writeSoftwareLog("\n#{reason}\n#{frames.join("\n")}\n")
                summary = Interface.summary(reason, Interface::Default::TaskStopped)
                message = Interface.conflictReport(reason)

                if message.empty?
                    message = report.try(&.call(frames, summary, fields.first == "true")).to_s
                end

                if message.empty?
                    title = Notification.errorHeading("Installation task failed", installation: true)
                    message = "\n#{title}\n\nReason: #{summary.colorize(Colour::Default::ErrorDetails)}\n"
                end
                finishStageOutput(keepPane: true)
                writeOutput(text: message)
                @loggingReport = true
            rescue exception
                @loggingReport = false
            ensure
                @traceData = IO::Memory.new
            end

            # Marks a task notification only when a generated installation task is running.
            # Example: ordinary ISM commands print without adding any stream markers.
            def self.signalTaskNotification(event : String)
                token = @@taskToken

                if token
                    signal(token: token, event: event)
                end
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            # Sends a task event through the captured output stream.
            # Example: stage-output opens the pane before configure starts writing.
            def self.signal(token : String, event : String)
                STDOUT.print "#{Default::EventStart}ISM-#{token}:#{event}#{Default::EventEnd}"
                STDOUT.flush
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            # Sends completion names to the parent without writing them to the terminal or log.
            def self.sendKernelSymbols(token : String, symbols : Array(String))
                signal(token: token, event: Default::KernelSymbolsStartEvent)
                events = String.build do |output|
                    symbols.each do |symbol|
                        output << Default::EventStart << "ISM-" << token << ":" << Default::KernelSymbolEventPrefix << symbol << Default::EventEnd
                    end
                end
                STDOUT.print(events)
                STDOUT.flush
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            # Routes task events, logs and terminal output in the order the task sends them.
            # Example: a software event switches to that software's existing log filename.
            def readTask(input : IO, replies : IO? = nil)
                buffer = Bytes.new(Default::ReadSize)

                if @terminal && input.is_a?(IO::FileDescriptor)
                    input.read_timeout = Default::RefreshInterval
                end

                loop do
                    begin
                        size = input.read(buffer)
                    rescue IO::TimeoutError
                        refreshStageView
                        next
                    end

                    if size == 0
                        break
                    end

                    routeChunk(chunk: String.new(buffer[0, size]), replies: replies)
                    refreshStageView
                end

                event = @event

                if event
                    writeOutput(text: "#{Default::EventStart}#{event}")
                end
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            # Finds task events without delaying ordinary output until a newline.
            # Example: download progress with carriage returns stays live.
            private def routeChunk(chunk : String, replies : IO?)
                offset = 0

                while offset < chunk.bytesize
                    event = @event

                    if event
                        closing = chunk.byte_index(Default::EventEnd, offset)

                        if closing
                            event += chunk.byte_slice(offset, closing - offset)
                            @event = nil

                            if !dispatchEvent(message: event, replies: replies)
                                writeOutput(text: "#{Default::EventStart}#{event}#{Default::EventEnd}")
                            end

                            offset = closing + 1
                        else
                            event += chunk.byte_slice(offset, chunk.bytesize - offset)

                            if event.bytesize > Default::EventLimit
                                writeOutput(text: "#{Default::EventStart}#{event}")
                                @event = nil
                            else
                                @event = event
                            end

                            return
                        end
                    else
                        opening = chunk.byte_index(Default::EventStart, offset)

                        if !opening
                            writeOutput(text: chunk.byte_slice(offset, chunk.bytesize - offset))
                            return
                        end

                        writeOutput(text: chunk.byte_slice(offset, opening - offset))
                        @event = ""
                        offset = opening + 1
                    end
                end
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            # Filter the log independently so the pane receives the original stream.
            # Example: a truncated configure line is retained in full in its log.
            private def writeOutput(text : String)
                if @loggingReport
                    return
                end

                writeSoftwareLog(text: text)

                if @showingStageOutput && @terminal && !@showingNotification
                    text.each_line(chomp: false) do |fragment|
                        remaining = Default::PreviewBytes - @partialLine.bytesize

                        if remaining > 0
                            @partialLine += fragment.byte_slice(0, Math.min(fragment.bytesize, remaining))
                        end

                        if fragment.ends_with?('\n')
                            line = @partialLine.scrub.chomp
                            @partialLine = ""

                            if @firstStageLine && stageHeading?(line: line)
                                STDOUT.puts line
                                STDOUT.flush
                            else
                                recordStageLine(line: line)
                            end

                            @firstStageLine = false
                        end
                    end
                else
                    if @terminal
                        STDOUT.write(text.to_slice)
                    else
                        STDOUT.write(@plainOutput.filter(text: text).to_slice)
                    end
                    STDOUT.flush
                end
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            # Writes received task output and flushes it for readers following the live log.
            # Example: tail -f can read a line while the configure command is still running.
            private def writeSoftwareLog(text : String)
                log = @log

                if log
                    log.write(@logOutput.filter(text: text).to_slice)
                    log.flush
                end
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            property managerOperation : Bool = false

            # Retains the last process lines and flushes the current software log on interruption.
            def interrupt(signal : Signal?)
                message = Default::InterruptedInstallationLog

                if signal
                    message = Default::InterruptedInstallationSignalLog % {signal}
                end

                unless @managerOperation
                    writeSoftwareLog(text: "\n#{message}\n")
                end
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            ensure
                calculation = @kernelCalculation

                if calculation
                    calculation.interrupt
                    @kernelCalculation = nil
                end

                finish(success: false)
            end

            # Restores the terminal and closes the log even if the task stops halfway.
            # Example: an abrupt build failure leaves the last lines shaded above the log path.
            def finish(success : Bool)
                finishKernelCalculation
                finishStageOutput(keepPane: !success)

                if !success && !@managerOperation
                    logPath = @logPaths[@index]?

                    if @index >= 0 && logPath
                        STDOUT.puts
                        if reminder = @failureReminder
                            message = reminder.call(@index, @localPatches)

                            unless message.empty?
                                writeSoftwareLog(message)
                                STDOUT.print(@terminal ? message : @plainOutput.filter(message))
                            end
                        end

                        path = @terminal ? logPath.colorize(ISM::Core::Colour::Default::Green).to_s : logPath
                        STDOUT.puts (Default::BuildLogPathPrefix % {path})
                    end
                end
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            ensure
                closeLog
                STDOUT.flush
            end

            # Handles only events belonging to the current generated task.
            # Example: ordinary compiler output containing escape sequences stays in the log.
            private def dispatchEvent(message : String, replies : IO?) : Bool
                prefix = "ISM-#{@token}:"

                if !message.starts_with?(prefix)
                    return false
                end

                event = message[prefix.size..]

                case event
                when .starts_with?(Parallelism::Default::Event)
                    count = event.lchop(Parallelism::Default::Event)

                    unless CommandLine::Settings::Default::JobNumber.matches?(count)
                        raise ArgumentError.new(Parallelism::Default::Invalid)
                    end

                    replyToKernelQuestion(question: Parallelism::Default::Question % count, replies: replies)
                when .starts_with?(ISM::Log::Default::Forward)
                    status, _, detail = event.lchop(ISM::Log::Default::Forward).partition(' ')

                    if {ISM::Log::Default::Started, ISM::Log::Default::Completed, ISM::Log::Default::Failed}.includes?(status)
                        ISM::Log.event(kind: ISM::Log::Default::Command, status: status, detail: detail)
                    end
                when .starts_with?(Default::LocalPatchEvent)
                    @localPatches << event.lchop(Default::LocalPatchEvent)
                when .starts_with?(Default::TracePart)
                    @traceData << event.lchop(Default::TracePart)
                when Default::TraceEnd
                    displayTaskTrace
                when Default::ReportEnd
                    @loggingReport = false
                when "software"
                    startSoftware
                when "packages-complete"
                    finishStageOutput
                    closeLog
                when "stage-output"
                    @showingStageOutput = true
                    @firstStageLine = true
                when "end-stage-output"
                    finishStageOutput(animate: true)
                when Default::InstallerCommandStartEvent
                    startInstallerCommandOutput
                when Default::InstallerCommandEndEvent
                    finishInstallerCommandOutput(success: true)
                when .starts_with?(Software::BuildRequirements::Default::WarningEvent)
                    pair = event.lchop(Software::BuildRequirements::Default::WarningEvent).split(Software::BuildRequirements::Default::Separator)

                    if pair.size == 2 && pair.all? { |driver| Software::BuildRequirements::Default::Drivers.has_key?(driver) }
                        warning = Software::BuildRequirements::Default::Warning % {pair.first, pair.last}

                        pauseStageView
                        STDERR.puts(warning.colorize(Colour::Default::Amber))

                        @showingNotification = false
                    end
                when Default::InstallerCommandFailureEvent
                    finishInstallerCommandOutput(success: false)
                when "notification"
                    pauseStageView
                when "end-notification"
                    @showingNotification = false
                when "stage-failure"
                    finishStageOutput(keepPane: true)
                when KernelCalculationOutput::Default::StartEvent
                    finishKernelCalculation
                    pauseStageView
                    @kernelCalculation = KernelCalculationOutput.new(forwarded: false, terminal: @terminal)
                when KernelCalculationOutput::Default::EndEvent
                    finishKernelCalculation
                when KernelCalculationOutput::Default::CandidateCheckedEvent
                    @kernelCalculation.try do |calculation|
                        calculation.candidateChecked
                    end
                when .starts_with?(KernelCalculationOutput::Default::SymbolEvent)
                    @kernelCalculation.try do |calculation|
                        calculation.displayAttempt(attempt: event.lchop(KernelCalculationOutput::Default::SymbolEvent))
                    end
                when Default::KernelExploreEvent
                    replyToKernelQuestion(question: Notification::Default::KernelExploreQuestion, replies: replies)
                when Default::KernelImageEvent
                    replyToKernelQuestion(question: Notification::Default::KernelImageQuestion, replies: replies)
                when Default::KernelSourceEvent
                    replyToKernelQuestion(question: Notification::Default::KernelSourceQuestion, replies: replies)
                when Default::KernelDefaultsEvent
                    replyToKernelQuestion(question: Notification::Default::KernelDefaultsQuestion, replies: replies)
                when Default::KernelApplyEvent
                    replyToKernelQuestion(question: Notification::Default::KernelApplyQuestion, replies: replies)
                when Default::KernelReplaceEvent
                    replyToKernelQuestion(question: Notification::Default::KernelReplaceQuestion, replies: replies)
                when Default::KernelSymbolsStartEvent
                    @kernelSymbols.clear
                when .starts_with?(Default::KernelSymbolEventPrefix)
                    @kernelSymbols << event.lchop(Default::KernelSymbolEventPrefix)
                when Default::KernelEditEvent
                    replyToKernelSymbolPrompt(replies: replies, replacement: false)
                when Default::KernelReplacementEvent
                    replyToKernelSymbolPrompt(replies: replies, replacement: true)
                when Default::KernelReplacementNumberEvent
                    replyToKernelReplacementNumber(replies: replies)
                when "report"
                    title = Notification::Default::InstallationDetailsText
                    writeSoftwareLog(text: "\n#{title}\n")
                    STDOUT.puts
                    Notification.installationBand(text: title, terminal: @terminal)
                else
                    return false
                end

                return true
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            # Clears the separate calculation line before restoring the installation pane.
            private def finishKernelCalculation
                calculation = @kernelCalculation

                if calculation
                    calculation.finish
                    @kernelCalculation = nil
                    @showingNotification = false
                end
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            # Asks in the parent terminal and sends only a yes/no reply to the task.
            private def replyToKernelQuestion(question : String, replies : IO?)
                if !replies
                    return
                end

                pauseStageView
                accepted = Notification.kernelResolutionAgreement(question: question, terminal: Terminal.isInteractive && STDIN.tty?)
                replies.puts(accepted ? Default::KernelAcceptedReply : Default::KernelDeclinedReply)
                replies.flush
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            ensure
                @showingNotification = false
            end

            # Reads symbol input on the parent terminal while the generated task waits.
            private def replyToKernelSymbolPrompt(replies : IO?, replacement : Bool)
                if !replies
                    return
                end

                pauseStageView
                answer : String? = nil

                if Terminal.isInteractive && STDIN.tty?
                    if replacement
                        answer = Notification.readKernelSymbol(prompt: Notification::Default::KernelReplacementPrompt, symbols: @kernelSymbols)
                    else
                        answer = Notification.readKernelEdit(symbols: @kernelSymbols)
                    end
                end

                replies.puts(answer || Default::KernelNoInputReply)
                replies.flush
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            ensure
                @showingNotification = false
            end

            # Keeps the numbered selection outside the output pane.
            private def replyToKernelReplacementNumber(replies : IO?)
                if !replies
                    return
                end

                pauseStageView
                answer : String? = nil

                if Terminal.isInteractive && STDIN.tty?
                    answer = Notification.readKernelReplacementNumber
                end

                replies.puts(answer || Default::KernelNoInputReply)
                replies.flush
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            ensure
                @showingNotification = false
            end

            # Opens the next log before printing the software's first notification.
            # Example: the second software starts after one blank teal separator row.
            private def startSoftware
                finishStageOutput
                nextIndex = @index + 1
                path = @logPaths[nextIndex]?

                if !path
                    raise IO::Error.new(ISM::Core::InstallationOutput::Default::UnexpectedInstallationEntryMessage)
                end

                closeLog
                @plainOutput = Terminal::OutputFilter.new
                @logOutput = Terminal::OutputFilter.new(preserveStyles: true)
                @log = File.open(path, "w")
                @localPatches.clear
                @index = nextIndex

                if @index > 0
                    Notification.separator(terminal: @terminal)
                end
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            # Closes the current log before another software takes its place.
            # Example: cleanup also closes the final log after the task exits.
            private def closeLog
                log = @log

                if log
                    begin
                        log << @logOutput.finish
                    ensure
                        log.close
                        @log = nil
                    end
                end
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            # Keeps the main stage notification above the shaded output pane.
            # Example: the green Configuring notification stays above the latest configure output.
            private def stageHeading?(line : String) : Bool
                plain = line.gsub(Default::TerminalEscapePattern, "")
                marker = "#{Notification::Default::ProcessNotificationCharacters} "
                return plain.starts_with?("#{marker}#{Notification::Default::ConfigureText}") ||
                       plain.starts_with?("#{marker}#{Notification::Default::BuildText}") ||
                       plain.starts_with?("#{marker}#{Notification::Default::InstallText}")
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            # Retains only the latest lines for display and redraws at most ten times per second.
            # Example: an install with thousands of lines keeps the same view size.
            private def recordStageLine(line : String)
                if @recentLines.size == Default::ViewRows
                    @recentLines.shift
                end

                @recentLines << line
                @stageViewDirty = true
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            # Refreshes the view when output changes or the terminal has resized.
            # Example: an idle compiler still reacts to a resize on the read timeout.
            private def refreshStageView
                if !@terminal || !@showingStageOutput || @showingNotification || @recentLines.empty?
                    return
                end

                now = Time.instant
                lastDraw = @lastDraw

                if lastDraw && now - lastDraw < Default::RefreshInterval
                    return
                end

                size = Notification.outputTerminalSize

                if (progress = @sourceProgress) && (finished = progress.finished) && now - finished > 2.seconds
                    @sourceProgress = nil
                    @stageViewDirty = true
                end

                if @stageViewDirty || size != @viewSize || @sourceProgress
                    columns, height = size
                    drawBuildView(columns: columns, height: height)
                    @viewSize = size
                    @stageViewDirty = false
                end

                @lastDraw = now
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            # Clears the pane temporarily so the next notification is printed permanently.
            # Example: existing compiler lines can redraw below a subprocess notification.
            private def pauseStageView
                @showingNotification = true

                if @rowsDrawn > 0
                    _, height = Notification.outputTerminalSize
                    clearStageView(height: height)
                    @stageViewDirty = true
                end
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            def self.frameTitle(title : String, width : Int32) : String
                margin = " " * Default::ViewSideMargin
                text = Terminal.padded(text: " #{title}", width: width)
                bar = text.colorize(Colour::Default::FrameTitle).back(Colour::Default::FrameTitleBackground).bold

                "#{margin}#{bar}"
            rescue failure
                ISM::Error.propagate(failure)
            end

            # Draws the latest build lines with equal space on both sides of the pane.
            # Example: an 80-column terminal shows a 78-column pane.
            private def drawBuildView(columns : Int32, height : Int32)
                if !@terminal
                    return
                end

                clearStageView(height: height)
                titleRows = Colorize.enabled? && columns >= 4 && height > 4 ? Default::ViewTitleRows : 0
                extra = @sourceProgress.try(&.visible) || [] of String

                if height < 16 || columns < 76
                    extra = [] of String
                end

                rowCount = Math.min(Default::ViewRows, Math.max(height - 3 - titleRows - extra.size, 0))
                margin = " " * Default::ViewSideMargin
                width = columns - Default::ViewSideMargin * 2

                if rowCount == 0 || width <= 0
                    return
                end

                rows = @recentLines.to_a.last(rowCount)

                if rows.empty?
                    return
                end

                STDOUT.puts

                if titleRows > 0
                    STDOUT.puts InstallationOutput.frameTitle(title: Default::ViewTitle, width: width)
                end

                rows.each do |line|
                    text = formatStageLine(line: line, width: width)
                    paneText = text.colorize(ISM::Core::Colour::Default::White).back(ISM::Core::Colour::Default::BuildOutputBackground)
                    STDOUT.puts "#{margin}#{paneText}"
                end

                extra.each { |line| STDOUT.puts line }

                @rowsDrawn = rows.size + titleRows + extra.size

                STDOUT.flush
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            # Removes exactly the rows occupied by the previous build view.
            # Example: the next installation status is printed where the view began.
            private def clearStageView(height : Int32)
                if @rowsDrawn > 0
                    count = Math.min(@rowsDrawn + 1, Math.max(height - 1, 0))

                    if count > 0
                        STDOUT.print("\r\e[#{count}A\e[J")
                    end
                end

                @rowsDrawn = 0
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            # Makes compiler lines safe to redraw without moving the terminal cursor.
            # Example: tabs become spaces in the view while the original bytes stay in the log.
            private def formatStageLine(line : String, width : Int32) : String
                printable = line.scrub

                if !Terminal.supportsUnicode
                    printable = printable.tr("‘’“”", "''\"\"").gsub(Default::NonAsciiPattern, "?")
                end

                text = printable.gsub(Default::TerminalEscapePattern, "").gsub('\t', "    ").gsub(Default::ControlPattern, "?")
                return Terminal.padded(text: text, width: width)
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            # Closes the shaded pane from the bottom up and leaves the cursor at its first row.
            # Example: the title disappears after the last output line.
            private def animateStageClose
                loop do
                    _, height = Notification.outputTerminalSize
                    @rowsDrawn = Math.min(@rowsDrawn, Math.max(height - 2, 0))

                    if @rowsDrawn == 0
                        break
                    end

                    STDOUT.print("\r\e[1A\e[2K")
                    STDOUT.flush
                    @rowsDrawn -= 1

                    if @rowsDrawn > 0
                        sleep(Default::ClosingFrameInterval)
                    end
                end

                _, height = Notification.outputTerminalSize

                if height > 1
                    STDOUT.print("\r\e[1A\e[2K")
                    STDOUT.flush
                end
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            # Draws the final lines, including any unfinished line, once outside the live redraw cycle.
            # Example: a command that exits before writing a newline still has its last text displayed.
            private def freezeStageView
                if !@partialLine.empty?
                    recordStageLine(line: @partialLine.scrub)
                end

                columns, height = Notification.outputTerminalSize
                drawBuildView(columns: columns, height: height)
                @rowsDrawn = 0
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            # Gives a helper its own pane only if a lifecycle step is not already displaying one.
            # Example: runMakeCommand inside build keeps using the pane opened by the generated task.
            private def startInstallerCommandOutput
                if @showingStageOutput
                    return
                end

                @showingStageOutput = true
                @installerCommandOwnsPane = true
                @firstStageLine = false
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            # Flushes fast command output before closing a helper-owned pane.
            # Example: a one-line diagnostic stays visible when a command returns a failure.
            private def finishInstallerCommandOutput(success : Bool)
                unless @installerCommandOwnsPane
                    return
                end

                finishStageOutput(animate: success, keepPane: !success)
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            # Draws pending output before closing, including commands that finish within one pipe read.
            private def drawCompletedStageOutput
                if !@terminal || !@showingStageOutput || @showingNotification
                    return
                end

                if !@partialLine.empty?
                    recordStageLine(line: @partialLine.scrub)
                    @partialLine = ""
                end

                if @stageViewDirty && !@recentLines.empty?
                    columns, height = Notification.outputTerminalSize
                    drawBuildView(columns: columns, height: height)
                end
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            # Retires a stage pane, leaving the final shaded lines visible on failure.
            # Example: the error report follows the final pane and is printed on the normal background.
            private def finishStageOutput(animate : Bool = false, keepPane : Bool = false)
                if animate
                    drawCompletedStageOutput
                end

                if keepPane && @terminal && @showingStageOutput
                    freezeStageView
                elsif @rowsDrawn > 0
                    if animate
                        animateStageClose
                    else
                        _, height = Notification.outputTerminalSize
                        clearStageView(height: height)
                    end
                end

                @recentLines.clear
                @partialLine = ""
                @showingStageOutput = false
                @installerCommandOwnsPane = false
                @stageViewDirty = false
                @lastDraw = nil
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

        end
    end
end
