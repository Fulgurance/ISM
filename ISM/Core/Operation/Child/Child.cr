class ISM::Core::Operation::Child < ::Process

    def initialize(@scope : ISM::Core::Operation, command : String, args : Enumerable(String)? = nil,
                   env : Env = nil, clear_env : Bool = true, shell : Bool = false,
                   input : Stdio = Redirect::Close, output : Stdio = Redirect::Close,
                   error : Stdio = Redirect::Close, chdir : String? = nil, detached = false)
        begin
            source = stdio_to_fd(input, for: STDIN)
            target = stdio_to_fd(output, for: STDOUT)
            diagnostics = stdio_to_fd(error, for: STDERR)
            argv = Crystal::System::Process.prepare_args(command, args, shell)
            pid = Crystal::System::Process.spawnOperation(argv: argv, env: env, clear_env: clear_env,
                input: source, output: target, error: diagnostics, chdir: chdir, group: @scope.descriptor, detached: detached)

            super(Crystal::System::Process.new(pid))
        rescue failure
            close
            ISM::Error.propagate(failure)
        ensure
            { {source, input, STDIN}, {target, output, STDOUT}, {diagnostics, error, STDERR} }.each do |io, original, standard|
                if io && !io.in?(original, standard)
                    io.close
                end
            end
        end
    end

    # Pin before checking liveness. A finished Process has a closed wait
    # channel even if its numeric PID has already been assigned again.
    def signal(signal : Signal) : Nil
        descriptor = LibC.openProcessDescriptor(pid.to_i32, 0)

        if descriptor.negative?
            if Errno.value == Errno::ESRCH
                return
            end

            raise RuntimeError.from_errno(ISM::Core::InstallationChildren::Default::SignalFailure % pid)
        end

        begin
            if exists?
                ISM::Core::InstallationChildren.sendSignal(descriptor: descriptor, signal: signal, pid: pid.to_i32)
            end
        ensure
            LibC.close(descriptor)
        end
    rescue failure
        ISM::Error.propagate(failure)
    end

    def terminate(*, graceful : Bool = true) : Nil
        signal(signal: graceful ? Signal::TERM : Signal::KILL)
    rescue failure
        ISM::Error.propagate(failure)
    end

    def wait : Process::Status
        super
    rescue failure
        ISM::Error.propagate(failure)
    ensure
        @scope.finish(retain: true)
    end
end
