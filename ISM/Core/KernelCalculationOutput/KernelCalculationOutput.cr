module ISM
    module Core
        class KernelCalculationOutput

            class_property activeTerminalDisplay : KernelCalculationOutput?

            # Clears the terminal display without waiting on its animation fiber.
            def self.interruptActive
                display = @@activeTerminalDisplay

                if display
                    display.interrupt
                end
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            # Starts the progress line in the process that owns the terminal.
            # Example: a generated install task sends events to its parent instead of drawing in the pane.
            def initialize(@forwarded : Bool = !InstallationOutput.taskToken.nil?, @terminal : Bool = Terminal.supportsAnimation,
                           @independent : Bool = false)
                @started = Time.instant
                @lastSymbol = @started - Default::SymbolInterval
                @symbol = ""
                @value = ""
                @checkedCandidates = 0_u64
                @frame = 0
                @interrupted = false
                @detailsRows = 0
                @displayedDetails = Array(String).new
                @detailDimensions = {0, 0}
                @animationStarted = false
                @stop = Channel(Nil).new
                @stopped = Channel(Nil).new

                ISM::Error.guard do
                    if @forwarded
                        InstallationOutput.signalTaskNotification(event: Default::StartEvent)
                    elsif @terminal
                        KernelCalculationOutput.activeTerminalDisplay = self

                        begin
                            draw
                            # A software planner can block its scheduler while joining provider workers.
                            if @independent
                                Fiber::ExecutionContext::Isolated.new(Default::SoftwareDisplayName) do
                                    animate
                                end
                            else
                                spawn animate
                            end

                            @animationStarted = true
                        rescue exception
                            interrupt
                            raise exception
                        end
                    else
                        STDOUT.puts("#{calculationTitle}#{animationText}")
                    end
                end
            end

            # Keeps the latest symbol and limits event traffic from the recursive search.
            # Example: an empty symbol switches back to elapsed time while Linux checks a candidate.
            def update(symbol : String, value : String = "")
                now = Time.instant

                if !symbol.empty? && now - @lastSymbol < Default::SymbolInterval
                    return
                end

                @lastSymbol = now
                @symbol = symbol
                @value = value

                if @forwarded
                    InstallationOutput.signalTaskNotification(event: "#{Default::SymbolEvent}#{symbol}=#{value}")
                elsif @terminal
                    Fiber.yield
                end
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            # Records a completed Linux check in the process that owns the display.
            def candidateChecked
                if @forwarded
                    InstallationOutput.signalTaskNotification(event: Default::CandidateCheckedEvent)
                else
                    @checkedCandidates += 1
                end
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            # Accepts a trial setting from the generated task.
            # Example: FB=y displays CONFIG_FB=y as the current trial.
            def displayAttempt(attempt : String)
                @symbol, @value = attempt.split('=', 2)
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            # Draws the animation above a separate set of labelled details.
            private def draw
                STDOUT.print(Terminal::Default::HideCursor)
                refreshDetails
                Notification.calculationProgress(title: calculationTitle, text: animationText, frame: @frame)
                @frame += 1
            rescue exception
                restoreCursor
                raise exception
            end

            # Rewrites only changed details and erases the unused end after writing their new values.
            # Example: elapsed time can tick without clearing the current symbol or phase.
            private def refreshDetails
                dimensions = Notification.outputTerminalSize
                columns, height = dimensions
                visible = Math.max(0, height - 1)
                width = Math.max(0, columns - 1)
                details = renderedDetails(visible: visible, width: width)

                resized = dimensions != @detailDimensions

                if !resized && details == @displayedDetails
                    return
                end

                if !resized && details.size < @displayedDetails.size
                    details += Array.new(@displayedDetails.size - details.size, "")
                end

                details.each_with_index do |line, index|
                    STDOUT.print("\r\n")

                    if resized || line != @displayedDetails[index]?
                        STDOUT.print("#{line}\e[K")
                    end
                end

                moveAboveDetails(rows: details.size)
                @displayedDetails = details
                @detailsRows = details.size
                @detailDimensions = dimensions
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            # Format a frame before writing to the terminal so the planner never waits on terminal I/O.
            protected def renderedDetails(visible : Int32, width : Int32) : Array(String)
                return detailLines.first(visible).map do |label, lead, value, colour|
                    renderDetail(label: label, lead: lead, value: value, colour: colour, width: width)
                end
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            # Fits a labelled detail to the terminal before applying foreground colours.
            protected def renderDetail(label : String, lead : String, value : String, colour : ISM::Core::Colour::Value, width : Int32) : String
                leadWidth = Math.max(0, width - label.size)
                valueWidth = Math.max(0, leadWidth - lead.size)
                return "#{label[0, width].colorize(Colour::Default::White)}#{lead[0, leadWidth].colorize(Colour::Default::Amber)}#{Terminal.fit(text: value, width: valueWidth).colorize(colour)}"
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            # Provides the heading above the shared animated detail display.
            protected def calculationTitle : String
                return Default::Title
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            protected def animationText : String
                Default::AnimationText
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            # Formats elapsed wall time for each dependency display.
            protected def elapsedTime : String
                seconds = (Time.instant - @started).total_seconds.to_i64
                return Default::ElapsedFormat % {seconds // 3600, seconds // 60 % 60, seconds % 60}
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            # Returns each label, optional lead-in and value so clipping happens before adding terminal escapes.
            # Example: a native check displays None in grey.
            protected def detailLines : Array(Tuple(String, String, String, ISM::Core::Colour::Value))
                elapsed = elapsedTime
                symbol = Default::NoSymbol
                symbolColour = Colour::Default::DarkGray
                phase = Default::NativeCheck
                attemptLead = ""
                attemptValue = Default::CandidateAttempt
                attemptColour = Colour::Default::Green

                unless @symbol.empty?
                    symbol = Default::SymbolName % {@symbol}
                    symbolColour = Colour::Default::Red
                    phase = Default::PrerequisiteSearch
                    attemptLead = Default::SettingAttempt
                    attemptValue = Default::SettingFormat % {@symbol, @value}
                    attemptColour = Colour::Default::Red
                end

                return [{Default::ElapsedLabel, "", elapsed, Colour::Default::Amber},
                        {Default::SymbolLabel, "", symbol, symbolColour},
                        {Default::PhaseLabel, "", phase, Colour::Default::Green},
                        {Default::AttemptLabel, attemptLead, attemptValue, attemptColour},
                        {Default::CandidateLabel, "", @checkedCandidates.to_s, Colour::Default::Purple}] of Tuple(String, String, String, ISM::Core::Colour::Value)
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            # Returns the cursor to the animation row before drawing or clearing it.
            private def moveAboveDetails(rows : Int32)
                if rows > 0
                    STDOUT.print(Default::MoveUp % {rows})
                end

                STDOUT.print("\r")
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            # Clears all calculation rows so the next question starts at the heading.
            private def clear
                STDOUT.print("#{Terminal::Default::HideCursor}\r#{Default::ClearLine}")
                @detailsRows.times do
                    STDOUT.print("\r\n#{Default::ClearLine}")
                end

                moveAboveDetails(rows: @detailsRows)
                STDOUT.flush
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            # Wake the renderer and wait for its last write before restoring the cursor.
            private def stopAnimation
                if @animationStarted
                    @stop.close
                    @stopped.receive?
                    @animationStarted = false
                end
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            # Give an interactive prompt exclusive access to the terminal.
            def duringPrompt(&)
                unless @terminal && @independent && !@interrupted
                    return yield
                end
                stopAnimation
                clear
                restoreCursor
                answer = yield

                unless @interrupted
                    @displayedDetails.clear
                    @stop = Channel(Nil).new
                    @stopped = Channel(Nil).new
                    draw
                    Fiber::ExecutionContext::Isolated.new(Default::SoftwareDisplayName) { animate }

                    @animationStarted = true
                end
                answer
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            # Restores the display immediately during process shutdown.
            def interrupt
                if @terminal && !@interrupted
                    if @independent
                        stopAnimation
                    end

                    @interrupted = true
                    KernelCalculationOutput.activeTerminalDisplay = nil

                    begin
                        clear
                    ensure
                        restoreCursor
                    end
                end
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            # Advance the sweep and clock while the resolver is busy or waiting for workers.
            private def animate
                loop do
                    select
                    when @stop.receive?
                        break
                    when timeout(Default::FrameInterval)
                        if @interrupted
                            break
                        end

                        draw
                    end
                end
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            ensure
                @stopped.close
            end

            # Stops the sweep before the next question or diagnostic is printed.
            def finish
                if @forwarded
                    InstallationOutput.signalTaskNotification(event: Default::EndEvent)
                elsif @terminal && !@interrupted
                    stopAnimation
                    @interrupted = true
                    KernelCalculationOutput.activeTerminalDisplay = nil

                    begin
                        clear
                    ensure
                        restoreCursor
                    end
                end
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            # Restores the real cursor after the kernel display stops owning the terminal.
            private def restoreCursor
                STDOUT.print(Terminal::Default::ShowCursor)
                STDOUT.flush
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

        end
    end
end
