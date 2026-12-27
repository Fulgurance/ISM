class ISM::Core::Worker

    alias Message = Tuple(String, Bool, Hash(String, String), Array(String))
    getter key : String
    @workspace : TaskWorkspace?
    @compiler : Process?
    @diagnostics = IO::Memory.new

    @permissions : Hash(String, Array(String))

    def self.available?
        File::Info.executable?(Default::Launcher) && Process.run(command: Default::Launcher, args: Default::Probe, clear_env: true).success?
    rescue failure : File::Error
        false
    rescue failure
        ISM::Error.propagate(failure)
    end

    def self.compilerIdentity
        File.open(filename: Default::Compiler) { |input| Digest::SHA512.new.update(input).hexfinal }
    rescue failure
        ISM::Error.propagate(failure)
    end

    def initialize(@recipe : String, compiler : String, permissions : String)
        @permissions = Hash(String, Array(String)).from_json(permissions)
        @key = Digest::SHA512.hexdigest({compiler, Crystal::VERSION, Default::Runtime, @recipe, Default::Entry}.to_json)
    end

    private def kind(value : String)
        name = String.from_json(value)

        Default::Kinds.find { |item| item.to_s == name } || raise ArgumentError.new(Default::Invalid)
    rescue failure
        ISM::Error.propagate(failure)
    end

    private def accept(target : Software, separate : Bool, directories : Hash(String, String))
        unless directories.size.in?(1..Default::MaxDirectories) && directories.has_key?(Software::Default::MainBuildDirectoryEntry)
            raise ArgumentError.new(Default::Invalid)
        end

        directories.each do |label, path|
            unless label.bytesize <= Default::MaxPath && path.bytesize <= Default::MaxPath &&
                   Software::LocalTools.safeRelative(path: label) && Software::LocalTools.safeRelative(path: path.rchop('/'))
                raise ArgumentError.new(Default::Invalid)
            end
        end

        target.buildDirectory = separate
        target.buildDirectoryNames = directories
    rescue failure
        ISM::Error.propagate(failure)
    end

    private def serve(target : Software, phase : String, input : IO, output : IO)
        output.puts({target.buildDirectory, target.buildDirectoryNames}.to_json)
        output.flush
        called = false

        loop do
            request = input.gets(limit: Default::MaxMessage, chomp: false)

            unless request && request.ends_with?('\n')
                raise IO::Error.new(Default::Failed % phase)
            end

            operation, separate, directories, values = Message.from_json(request)

            accept(target: target, separate: separate, directories: directories)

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

    def run(target : Software, phase : String)
        file = verified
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
