class ISM::Core::Operation

    @@policy : Proc(String)?
    @@active = Set(Operation).new
    @@reported = Set(String).new
    @@storage : Operation?
    @@owner : Fiber?
    @@pending : Signal?
    @directory : String?
    @members : File?

    def self.start(&policy : -> String)
        InstallationChildren.supervise(enabled: true)
        @@policy = policy
    rescue failure
        ISM::Error.propagate(failure)
    end

    def self.shutdown
        begin
            InstallationChildren.stop do
                @@active.to_a.each(&.finish)
            end
        ensure
            @@active.to_a.each(&.finish)
        end
    rescue failure
        ISM::Error.propagate(failure)
    end

    # Serial storage steps share one group only inside the protected
    # transaction. Wait for an empty group between consecutive steps.
    def self.storage(**options)
        unless Fiber.current.same?(@@owner)
            return launch(**options).wait
        end

        scope = @@storage ||= new
        child = scope.spawnChild(**options)

        child.wait
    rescue failure
        ISM::Error.propagate(failure)
    end

    def self.launch(**options) : Process
        new.spawnChild(**options)
    rescue failure
        ISM::Error.propagate(failure)
    end

    def spawnChild(**options) : Process
        begin
            prepare
            Child.new(self, **options)
        rescue failure
            finish
            ISM::Error.propagate(failure)
        ensure
            closeInput
        end
    rescue failure
        ISM::Error.propagate(failure)
    end

    def descriptor
        @members.try(&.fd) || -1
    rescue failure
        ISM::Error.propagate(failure)
    end

    def closeInput
        @members.try(&.close)
        @members = nil
    rescue failure
        ISM::Error.propagate(failure)
    end

    private def record(method : String)
        if @@reported.add?(method)
            ISM::Log.event(kind: ISM::Log::Default::Command, status: ISM::Log::Default::Started, detail: method)

            if method == Default::Reduced
                STDERR.puts(method)
            end
        end
    rescue failure
        ISM::Error.propagate(failure)
    end

    # Only use the current hierarchy. Never move work above an existing limit.
    private def parent
        root = Linux::Memory::Default::Hierarchy
        mounts = File.read_lines(filename: Default::Mounts).select do |line|
            path = line.split(' ', 6)[4]
            path == root || path.starts_with?(root + "/")
        end

        unless mounts.size == 1 && mounts.first.split(' ', 6)[4] == root && mounts.first.includes?(Default::Unified)
            return
        end

        paths = Linux::Memory.groups

        paths.each do |path|
            info = File.info(path: path, follow_symlinks: false)

            unless info.directory? && info.owner_id == "0" && (info.permissions.value & 0o022).zero?
                raise IO::Error.new(Default::Missing)
            end
        end

        paths.first
    rescue failure
        ISM::Error.propagate(failure)
    end

    def prepare
        if directory = @directory
            Security.runAsSuperUser(propagate: true) do
                @members = File.open(filename: File.join(directory, Default::Members), mode: "w")
            end

            return
        end

        policy = @@policy.try(&.call)

        unless policy
            # A nested runtime inherits its supervisor's operation.
            return
        end

        if policy == Security::Policy::Default::Off
            return record(method: Default::Baseline)
        end

        Security.runAsSuperUser(propagate: true) do
            if base = parent
                path = File.join(base, Default::Prefix + Random::Secure.hex(16))

                begin
                    Dir.mkdir(path: path, mode: 0o700)

                    @directory = path

                    @@active << self

                    if File.exists?(File.join(path, Default::Kill))
                        @members = File.open(filename: File.join(path, Default::Members), mode: "w")
                        return record(method: Default::Protected)
                    end

                    finish
                rescue failure : File::AccessDeniedError
                    if @directory
                        raise failure
                    end
                rescue failure : File::Error
                    unless !@directory && failure.os_error == Errno::EROFS
                        raise failure
                    end
                end
            end
        end

        unless policy == Security::Policy::Default::Auto
            raise IO::Error.new(Default::Missing)
        end

        record(method: Default::Reduced)
    rescue failure
        ISM::Error.propagate(failure)
    end

    def finish(retain = false)
        if path = @directory
            Security.runAsSuperUser(propagate: true) do
                events = File.join(path, Default::Events)

                unless File.read_lines(filename: events).includes?(Default::Empty)
                    File.write(filename: File.join(path, Default::Kill), content: "1")

                    until File.read_lines(filename: events).includes?(Default::Empty)
                        LibC.pauseInstallationCleanup(InstallationChildren::Default::PollMicroseconds)
                    end
                end

                if retain && self.same?(@@storage)
                    return
                end

                Dir.delete(path: path)

                @directory = nil

                @@active.delete(self)
            end
        end
    rescue failure
        ISM::Error.propagate(failure)
    end

    def self.defer(signal : Signal)
        if @@owner
            unless @@pending
                @@pending = signal

                STDERR.puts(Default::Pending)
                spawn do
                    sleep Default::Reminder

                    if @@owner
                        STDERR.puts(Default::Waiting)
                    end
                end
            end

            return true
        end

        false
    rescue failure
        ISM::Error.propagate(failure)
    end

    def self.boundary
        if @@pending
            raise Interrupted.new(Default::Cancelled)
        end
    rescue failure
        ISM::Error.propagate(failure)
    end

    class Interrupted < Exception

    end

    def self.transaction(&)
        @@owner = Fiber.current

        yield
    rescue cancelled : Interrupted
        unless @@pending
            ISM::Error.propagate(cancelled)
        end
    rescue failure
        if @@pending
            Core::Notification.error(failure.message.to_s, nil, title: Default::StorageFailure)
        else
            ISM::Error.propagate(failure)
        end
    ensure
        scope = @@storage
        @@storage = nil

        scope.try(&.finish)

        @@owner = nil

        if signal = @@pending
            exit(ExitCode::SignalOffset + signal.value)
        end
    end
end
