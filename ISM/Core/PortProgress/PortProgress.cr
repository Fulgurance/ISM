module ISM
    class Core::PortProgress < Core::KernelCalculationOutput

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
                add.call(Core::KernelCalculationOutput::Default::PhaseLabel, @phase, Core::Colour::Default::Lavender)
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
end
