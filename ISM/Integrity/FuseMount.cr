module ISM::Integrity

    def self.fuseMissing
        begin
            info = File.info(path: FD::Worker, follow_symlinks: false)

            unless info.file? && info.owner_id == "0" && (info.permissions.value & 0o6022).zero? && info.permissions.value & 0o111 != 0
                raise IO::Error.new(Default::Unsafe % FD::Worker)
            end

            device = File.info(path: FD::Device, follow_symlinks: false)

            unless device.type.character_device?
                raise IO::Error.new(Default::Unsafe % FD::Device)
            end

            Core::Worker.identities(count: 5)
        rescue File::NotFoundError | Core::Worker::MissingRange
            return FD::Unsupported
        end

        nil
    rescue failure
        ISM::Error.propagate(failure)
    end

    private def self.startFuse(session, fresh = false)
        if reason = fuseMissing
            raise IO::Error.new(reason)
        end

        protectedDirectory(path: File.dirname(FD::Worker))

        path = File.join(session.workspace, Default::ImageView)
        jail = File.join(session.workspace, FD::Prefix)
        uid, gid = Core::Worker.identities(count: 5)
        arguments = [(uid + 4).to_s, (gid + 4).to_s, Process.pid.to_s]
        data = session.container.not_nil!
        body = session.fuseBody
        channel = Channel(Bool).new(1)
        mounted = false

        Dir.mkdir_p(path: path)
        Dir.mkdir_p(path: jail)
        File.open(filename: FD::Device, mode: "r+") do |device|
            options = "fd=#{device.fd},rootmode=40000,user_id=0,group_id=0,default_permissions,allow_other"

            if LibC.ismMount(source: FD::Prefix, target: path, filesystem: "fuse", flags: Core::Linux::Mount::Default::Restricted, options: options).negative?
                raise IO::Error.from_errno(FD::Failure)
            end

            mounted = true
            UNIXSocket.pair do |parent, child|
                parent.sync = true
                parent.read_timeout = 30.seconds
                parent.write_timeout = 30.seconds
                process = Process.new(command: FD::Worker, args: arguments, chdir: jail, env: FD::Environment, clear_env: true,
                    input: IO::FileDescriptor.new(fd: child.fd, close_on_finalize: false), output: device, error: data)
                session.stoppingFuse = false
                session.fuseProcess = process
                session.fuseExit = channel

                child.close
                spawn do
                    begin
                        status = process.wait
                        success = status.success? && session.stoppingFuse

                        if !success && session.fuseProcess == process
                            session.cancel.try(&.call)
                        end

                        channel.send(success)
                    rescue failure
                        channel.send(false)
                    end
                end

                parent.write_bytes(body.bytesize.to_u32, IO::ByteFormat::LittleEndian)
                parent.print(body)
                parent.write(session.leaves)

                unless parent.read_byte == FD::Ready
                    raise IO::Error.new(FD::Failure)
                end
            end
        end

        session.view = path
        verifyProjection(tree: path, entries: session.copyEntries, scan: fresh || session.preverify)
    rescue failure
        if session.fuseProcess && !session.fuseProcess.not_nil!.terminated?
            session.fuseProcess.not_nil!.signal(Signal::KILL)
        end

        if mounted && path
            Core::Linux::Mount.release(path: path)
        end

        session.view = nil
        session.container.try(&.close)
        session.container = nil
        session.fuseProcess = nil
        session.fuseExit = nil
        ISM::Error.propagate(failure)
    end

    private def self.stopFuse(session)
        process = session.fuseProcess.not_nil!
        channel = session.fuseExit.not_nil!
        path = session.view.not_nil!

        session.stoppingFuse = true

        Core::Linux::Mount.release(path: path)
        session.view = nil

        select
        when success = channel.receive
            unless success
                raise IO::Error.new(FD::Failure)
            end
        when timeout(10.seconds)
            raise IO::Error.new(FD::Failure)
        end
    rescue failure
        if process && !process.terminated?
            process.signal(Signal::KILL)
        end

        ISM::Error.propagate(failure)
    ensure
        session.fuseProcess = nil
        session.fuseExit = nil
    end

    def self.nextFusePhase(session)
        Core::Security.runAsSuperUser(propagate: true) do
            stopFuse(session: session)
            startFuse(session: session)
        end
    rescue failure
        ISM::Error.propagate(failure)
    end
end
