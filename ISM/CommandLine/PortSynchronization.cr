module ISM

    class Core::PortProgress < Core::KernelCalculationOutput

        module Default
            Seconds = "%d s"
            Minutes = "%d min %02d s"
            Hours = "%d h %02d min %02d s"
            Checking = "Checking registered ports"
            Local = "Checking local ports"
            Remote = "Synchronizing remote ports"
            Results = "Checking synchronization results"
            Catalogue = "Reading the software catalogue"
            LocalLabel = "Local ports: "
            RemoteLabel = "Remote ports: "
            SuccessLabel = "Successfully synchronized: "
            FailureLabel = "Failed synchronizations: "
            ActiveLabel = "Active synchronizations: "
            PortLabel = "Current port: "
            SoftwareLabel = "Current software: "
            CountLabel = "Software processed: "
            RemainingLabel = "Ports remaining: "
            ProcessedLabel = "Ports processed: "
        end

        @lock = Thread::Mutex.new
        @active = Hash(String, Time::Instant).new
        @phase = Default::Checking
        @port = ""
        @software = ""
        @count = 0
        @processed = 0
        @successful = 0
        @failed = 0

        def initialize(@total : Int32, @local : Int32, terminal : Bool = Core::Terminal.supportsAnimation)
            super(forwarded: false, terminal: terminal, independent: true)
        end

        def scan(phase : String, port : String, processed : Int32)
            @lock.synchronize do
                @phase = phase
                @port = port
                @software = ""
                @processed = processed
            end
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        def software(name : String)
            @lock.synchronize do
                @software = name.gsub(/[[:cntrl:]]/, "")
                @count += 1
            end
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        def startPort(port : ISM::Port)
            @lock.synchronize do
                @active[port.displayName] = Time.instant
                updatePhase
            end
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        def complete(port : ISM::Port, success : Bool)
            @lock.synchronize do
                @active.delete(port.displayName)
                unless @active.empty?
                    updatePhase
                end
                success ? (@successful += 1) : (@failed += 1)
            end
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        private def updatePhase
            remote = @active.each_key.any?(&.starts_with?(ISM::Port::Default::RemotePrefix))
            @phase = remote ? Default::Remote : Default::Local
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        protected def calculationTitle : String
            ISM::Option::Port::Synchronize::Default::SynchronizationTitle
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        protected def animationText : String
            CommandLine::Default::SynchronizationWaitingText
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        private def duration(seconds : Int64) : String
            if seconds >= 3600
                return Default::Hours % {seconds // 3600, seconds // 60 % 60, seconds % 60}
            elsif seconds >= 60
                return Default::Minutes % {seconds // 60, seconds % 60}
            end

            Default::Seconds % seconds
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        protected def renderedDetails(visible : Int32, width : Int32) : Array(String)
            @lock.synchronize do
                rows = Array(String).new

                if visible > 1
                    rows << ""
                end
                add = ->(label : String, value : String, colour : Core::Colour::Value) {
                    begin
                        rows << renderDetail(label, "", value, colour, width)
                    rescue ismFailure
                        ISM::Error.propagate(ismFailure)
                    end
                }
                now = Time.instant
                add.call(Core::KernelCalculationOutput::Default::ElapsedLabel, duration((now - @started).total_seconds.to_i64), Core::Colour::Default::Amber)
                add.call(Core::KernelCalculationOutput::Default::PhaseLabel, @phase, Core::Colour::Default::Blue)
                add.call(Default::LocalLabel, @local.to_s, Core::Colour::Default::Purple)
                add.call(Default::RemoteLabel, (@total - @local).to_s, Core::Colour::Default::Purple)
                remaining = @total - @processed

                if @phase == Default::Remote || @phase == Default::Local
                    remaining = @total - @successful - @failed
                    add.call(Default::SuccessLabel, @successful.to_s, Core::Colour::Default::Green)
                    add.call(Default::FailureLabel, @failed.to_s, Core::Colour::Default::Red)
                    add.call(Default::ActiveLabel, @active.size.to_s, Core::Colour::Default::Purple)
                    nameWidth = @active.keys.max_of? { |name| Core::Terminal.displayWidth(name) } || 0

                    @active.each do |name, started|
                        time = duration((now - started).total_seconds.to_i64)
                        available = width - time.size - 6

                        if available > 0
                            port = Core::Terminal.padded(name, Math.min(nameWidth, available))
                            rows << "    #{port.colorize(Core::Colour::Default::Purple)}  #{time.colorize(Core::Colour::Default::Amber)}"
                        else
                            add.call("", name, Core::Colour::Default::Purple)
                        end
                    end
                else
                    add.call(Default::PortLabel, @port, Core::Colour::Default::PortName)
                    if @phase == Default::Catalogue
                        add.call(Default::SoftwareLabel, @software, Core::Colour::Default::Green)
                        add.call(Default::CountLabel, @count.to_s, Core::Colour::Default::Green)
                    end
                    add.call(Default::ProcessedLabel, "#{@processed} / #{@total}", Core::Colour::Default::Green)
                end
                add.call(Default::RemainingLabel, remaining.to_s, Core::Colour::Default::Red)
                rows.first(visible)
            end
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end
    end

    class CommandLine

        def synchronizePorts(progress : Core::PortProgress) : Array(String)
            ports = @ports.uniq { |port| port.name }
            results = Channel(Tuple(Int32, Bool)).new
            successful = Array(Bool).new(ports.size, false)

            if ports.any? { |port| port.localDirectory }
                ports.each_with_index do |port, index|
                    if port.localDirectory
                        progress.startPort(port)
                        successful[index] = port.synchronize
                        progress.complete(port, successful[index])
                    end
                end
            end

            nextPort = 0
            running = 0

            until nextPort == ports.size && running == 0
                while nextPort < ports.size && running < Default::SynchronizationWorkerLimit
                    port = ports[nextPort]

                    if !port.localDirectory
                        progress.startPort(port)
                        startPortSynchronization(port: port, index: nextPort, results: results)
                        running += 1
                    end

                    nextPort += 1
                end

                if running == 0
                    break
                end

                index, synchronized = results.receive
                progress.complete(ports[index], synchronized)
                successful[index] = synchronized
                running -= 1
            end

            synchronizedPorts = Array(String).new
            index = 0

            while index < ports.size
                if successful[index]
                    synchronizedPorts << ports[index].name
                end

                index += 1
            end

            return synchronizedPorts

            rescue exception
                progress.finish
                ISM::Error.report(exception)
        end

        # Starts one port sync and reports its outcome to the animation loop.
        # Example: a failed fetch still sends false so the next port can start.
        private def startPortSynchronization(port : ISM::Port, index : Int32, results : Channel(Tuple(Int32, Bool)))
            spawn do
                synchronized = false

                begin
                    synchronized = port.synchronize
                ensure
                    results.send({index, synchronized})
                end
            end
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

    end

end
