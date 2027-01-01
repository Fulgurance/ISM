class ISM::Core::Worker

    alias Message = Tuple(String, Array(String))
    getter key : String
    @workspace : TaskWorkspace?
    @compiler : Process?
    @protectedProgram : File?
    @diagnostics = IO::Memory.new

    @permissions : Hash(String, Array(String))

    def self.verifyLauncher
        unless File.exists?(Default::Launcher)
            raise IO::Error.new(Default::MissingLauncher)
        end

        unless File.file?(Default::Launcher) && File::Info.executable?(Default::Launcher)
            raise IO::Error.new(Default::UnusableLauncher)
        end

        diagnostics = IO::Memory.new
        status = ISM::Core::Operation.launch(command: Default::Launcher, args: Default::Probe, clear_env: true,
                             chdir: "/", error: diagnostics).wait

        unless status.success?
            detail = diagnostics.to_s.scrub.gsub(/[^ -~]/, " ").strip[0, Default::ProbeDetailLimit]

            if detail.empty?
                detail = Default::ProbeStatus % status.to_s
            end

            raise IO::Error.new(Default::ProbeFailure % detail)
        end
    rescue failure
        ISM::Error.propagate(failure)
    end

    alias CompilerInputs = Hash(String, Tuple(String, String?))

    # Reuse a manager digest only after the opened file proves the same fs-verity
    # measurement. An ordinary compiler is always hashed again in the task.
    def self.compilerInputs(expected = CompilerInputs.new)
        inputs = CompilerInputs.new

        ([Default::Compiler, Default::NativeCompiler] + TaskProgram::Default::Toolchain).uniq.each do |path|
            if path != Default::NativeCompiler || File.file?(path)
                File.open(filename: path) do |file|
                    previous = expected[path]?
                    proof = Linux::FsVerity.compilerProof(file: file)

                    if previous && previous[1]
                        unless previous[1] == proof
                            raise IO::Error.new(Default::Unsafe)
                        end

                        inputs[path] = previous
                    else
                        digest = Digest::SHA512.new.update(file).hexfinal
                        inputs[path] = {digest, proof}
                    end
                end
            end
        end

        unless expected.empty? || inputs == expected
            raise IO::Error.new(Default::Unsafe)
        end

        inputs
    rescue failure
        ISM::Error.propagate(failure)
    end

    def self.compilerIdentity(inputs = compilerInputs)
        Digest::SHA512.hexdigest(inputs.to_json)
    rescue failure
        ISM::Error.propagate(failure)
    end

    def initialize(@recipe : String, compiler : String, permissions : String)
        @permissions = Hash(String, Array(String)).from_json(permissions)

        @key = Digest::SHA512.hexdigest({compiler, Crystal::DESCRIPTION, Default::CompilerFlags, Default::Runtime, @recipe, Default::Entry, permissions, TaskProgram.manifest}.to_json)
    end

    private def kind(value : String)
        name = String.from_json(value)

        Default::Kinds.find { |item| item.to_s == name } || raise ArgumentError.new(Default::Invalid)
    rescue failure
        ISM::Error.propagate(failure)
    end

    private def serve(target : Software, phase : String, input : IO, output : IO)
        called = false

        loop do
            request = input.gets(limit: Default::MaxMessage, chomp: false)

            unless request && request.ends_with?('\n')
                raise IO::Error.new(Default::Failed % phase)
            end

            operation, values = Message.from_json(request)

            if operation == Default::Finish
                output.puts(nil.to_json)
                output.flush
                return
            end

            name = Default::Aliases.fetch(operation, operation)

            unless @permissions[phase].includes?(name)
                raise ArgumentError.new(Default::Invalid)
            end

            target.startOperation(operation: operation)

            if Default::Phases.includes?(operation)
                if phase != operation || called
                    raise ArgumentError.new(Default::Invalid)
                end

                called = true

                case operation
                when "prepare"
                    target.prepare
                when "configure"
                    target.configure
                when "build"
                    target.build
                when "prepareInstallation"
                    target.prepareInstallation
                end

                output.puts(nil.to_json)
            else
                output.puts(dispatch(target: target, operation: operation, values: values))
            end

            output.flush
        end
    rescue failure
        ISM::Error.propagate(failure)
    end

    private def protectedProgram
        input, digest = verified

        TaskProgram.protect(name: TaskProgram::Default::Installer, input: input, expected: digest)
    rescue failure
        ISM::Error.propagate(failure)
    ensure
        input.try(&.close)
    end

    def run(target : Software, phase : String)
        pinned = @protectedProgram ||= protectedProgram
        file = File.open(filename: File.join(TaskProgram::Default::Descriptors, pinned.fd.to_s))
        arguments = Default::Launch + [file.fd.to_s, Default::Program]

        Default::Libraries.each do |path|
            if Dir.exists?(path)
                arguments.concat(["--ro-bind", path, path])
            end
        end

        filter = nil

        begin
            if Ism.buildSettings.systemCallFiltering != Security::Policy::Default::Off
                filter = CallFilter.attach(arguments: arguments, calls: CallFilter::Default::Worker)
            end

            arguments.concat(Default::PhaseRuntime)
            arguments.concat(["--", Default::Program, phase])
            file.close_on_exec = false
            process = launch(phase: phase, arguments: arguments)
        ensure
            filter.try(&.close)
            file.close
        end

        begin
            serve(target: target, phase: phase, input: process.output, output: process.input)
            process.input.close
            process.output.close

            status = process.wait

            if filter && (status.exit_code == CallFilter::Default::BlockedStatus || status.exit_signal? == Signal::SYS)
                raise IO::Error.new(CallFilter::Default::Blocked % phase)
            end

            unless status.success?
                raise IO::Error.new(Default::Failed % phase)
            end
        ensure
            unless process.terminated?
                process.terminate
                process.wait
            end
        end
    rescue failure
        ISM::Error.propagate(failure)
    end

end
