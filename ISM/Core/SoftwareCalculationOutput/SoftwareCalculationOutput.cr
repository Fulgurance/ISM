module ISM
    module Core
        class SoftwareCalculationOutput < KernelCalculationOutput

            @displayLock = Thread::Mutex.new

            # Opens the same live display used for kernel calculations in install and update planning.
            def initialize(initialRequests : Int32, @terminalOutput : Bool = Terminal.supportsAnimation)
                @requestName = ""
                @requestLabel = ""

                if initialRequests == 1 && (item = Ism.requestedSoftwares.first?)
                    @requestName = item.fullVersionName
                    @requestLabel = item.colouredFullVersionName
                end

                @detected = 0
                @corrected = 0
                @checked = Set(String).new
                @currentPort = ""
                @current = ""
                @currentPass = ""
                @phase = Default::Discovering
                @pending = initialRequests
                @planned = 0
                @treesBuilt = 0
                @pendingLabel = Default::PendingLabel
                @lastYield = Time.instant
                super(forwarded: false, terminal: @terminalOutput, independent: true)
            end

            # Read one consistent set of counters, labels and colours for the whole frame.
            protected def renderedDetails(visible : Int32, width : Int32) : Array(String)
                @displayLock.synchronize do
                    details = super(visible: visible, width: width)

                    if visible >= details.size + 2
                        details.insert(0, "")
                        details.insert(details.size - 3, "")
                    end
                    details
                end
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            # Publish each phase and its matching software together, including a new planning pass.
            def request(port : String, software : String, pass : String, pending : Int32, planned : Int32,
                        phase : String = Default::Discovering)
                @displayLock.synchronize do
                    @phase = phase

                    if phase == Default::Building || phase == Default::Ordering
                        @pendingLabel = Default::TreesLabel
                    else
                        @pendingLabel = Default::PendingLabel
                    end

                    @currentPort = port
                    @current = software
                    @currentPass = pass
                    @pending = pending
                    @planned = planned
                end

                tick
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            # Count a software version once even when several parents request it.
            def checked(key : String)
                @displayLock.synchronize do
                    @checked.add(key)
                end
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            # Keep discovery counters visible during conflict checks.
            def checkConflicts(planned : Int32)
                request(port: "", software: "", pass: "", pending: 0, planned: planned, phase: Default::Checking)
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            # Identify time spent reading installed ELF dependencies before planning rebuilds.
            def checkLibraries(planned : Int32)
                request(port: "", software: "", pass: "", pending: 0, planned: planned, phase: Default::Libraries)
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            # Track how many planned entries still need dependency trees.
            def buildTree(software : Software::Information, remaining : Int32, planned : Int32)
                request(port: software.port, software: software.name, pass: software.getEnabledPass,
                        pending: remaining, planned: planned, phase: Default::Building)
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            # Check advisories outside the display lock so file reads cannot pause the animation.
            def securityCheck(plan : Array(Software::Information), review : Security::Assessment)
                @displayLock.synchronize do
                    @detected = 0
                    @corrected = 0
                end

                plan.each do |software|
                    request(port: software.port, software: software.name, pass: software.getEnabledPass,
                            pending: 0, planned: plan.size, phase: Default::SecurityPhase)

                    review.relevant(software: software).each do |entry|
                        corrected = review.corrected(software: software, advisory: entry, installed: false)

                        @displayLock.synchronize do
                            @detected += 1

                            if corrected
                                @corrected += 1
                            end
                        end
                    end
                end
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            # Count completed plan entries after their trees have been checked.
            def treeBuilt
                @displayLock.synchronize do
                    @treesBuilt += 1
                end
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            # Clear the current software while ordering the final plan.
            def orderPlan(planned : Int32)
                request(port: "", software: "", pass: "", pending: 0, planned: planned, phase: Default::Ordering)
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            # Continue servicing the main fibre's signal handlers during CPU-heavy loops.
            def tick
                if @terminalOutput
                    now = Time.instant

                    if now - @lastYield >= Default::YieldInterval
                        @lastYield = now
                        Fiber.yield
                    end
                end
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            protected def calculationTitle : String
                return Default::Title
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            protected def animationText : String
                CommandLine::Default::CalculationWaitingText
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            # Uses the same port, software and active-option colours as the installation list.
            protected def renderDetail(label : String, lead : String, value : String, colour : ISM::Core::Colour::Value, width : Int32) : String
                if label == Default::Requested
                    text = label + @requestLabel

                    if Interface.size(text) <= width
                        return text
                    end
                end

                unless {Default::SoftwareLabel, Default::PhaseLabel, Default::Requested}.includes?(label)
                    label = ("    " + label.rstrip(": ")).ljust(Default::StatsWidth)
                end

                if label != Default::SoftwareLabel || @current.empty?
                    return super(label: label, lead: lead, value: value, colour: colour, width: width)
                end

                port = ISM::Port.displayName(name: @currentPort)
                portColour = Colour::Default::Red

                if port.starts_with?(ISM::Port::Default::LocalPrefix)
                    portColour = Colour::Default::PortName
                end

                parts = [{label, Colour::Default::White},
                         {port, portColour},
                         {":", Colour::Default::White},
                         {@current, Colour::Default::Green}] of Tuple(String, ISM::Core::Colour::Value)

                unless @currentPass.empty?
                    parts << {Default::PassFormat % {@currentPass}, Colour::Default::Yellow}
                end

                remaining = width

                return String.build do |output|
                    parts.each do |text, partColour|
                        clipped = Terminal.fit(text: text, width: remaining)
                        output << clipped.colorize(partColour)
                        remaining -= Terminal.displayWidth(text: clipped)
                    end
                end
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            # Reports discovered work without treating it as a known total.
            protected def detailLines : Array(Tuple(String, String, String, ISM::Core::Colour::Value))
                current = @current
                colour = Colour::Default::Green

                if current.empty?
                    current = Default::NoSoftware
                    colour = Colour::Default::DarkGray
                end

                checkedLabel = Default::CheckedLabel % {Notification.softwareCountNoun(count: @checked.size).capitalize}
                planLabel = Default::PlanLabel % {Notification.softwareCountNoun(count: @planned).capitalize}
                lines = [{Default::PhaseLabel, "", @phase, Colour::Default::Amber},
                        {Default::SoftwareLabel, "", current, colour},
                        {checkedLabel, "", @checked.size.to_s, Colour::Default::Green}] of Tuple(String, String, String, ISM::Core::Colour::Value)

                unless @requestName.empty?
                    lines.unshift({Default::Requested, "", @requestName, Colour::Default::Green})
                end

                if @detected > 0
                    lines << {Default::DetectedLabel, "", @detected.to_s, Colour::Default::SoftRed}
                    lines << {Default::CorrectedLabel, "", @corrected.to_s, Colour::Default::Green}
                end

                pending = {@pendingLabel, "", @pending.to_s, Colour::Default::SoftRed}
                plan = {planLabel, "", @planned.to_s, Colour::Default::Green}

                if @pendingLabel == Default::TreesLabel
                    lines << plan
                    lines << {Default::TreesBuiltLabel, "", @treesBuilt.to_s, Colour::Default::Green}
                    lines << pending
                else
                    lines << pending
                    lines << plan
                end

                return lines
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

        end
    end
end
