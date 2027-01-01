module ISM::Log
    class_getter current : Session?
    class_property hidden = false
    class_property storageFailure = false

    def self.start(command : String)
        session = Session.open(root: Default::Root, command: command)

        @@current = session

        session.event(kind: Default::Session, status: Default::Started, detail: command)
        at_exit do |code, _|
            finish(code: code)
        end
    rescue
        STDERR.puts Default::Unavailable
    end

    def self.finish(code : Int32)
        session = current

        STDOUT.flush
        STDERR.flush
        @@current = nil

        if session
            session.finish(code: code)

            if code != 0 && !session.notified && !session.broken?
                STDERR.puts "\n#{Default::Hint}#{session.path.colorize(Core::Colour::Default::Green)}"
            end
        end
    rescue
        STDERR.puts Default::Unavailable
    end

    def self.capture(stream : IO, data : Bytes)
        if (session = current) && !session.broken? && !hidden
            session.capture(text: String.new(data), channel: stream.same?(STDOUT) ? 0 : 1)
        end
    rescue
        current.try &.warn
    end

    def self.event(kind : String, status : String, detail : String = "", durable = false)
        if session = current
            session.event(kind: kind, status: status, detail: detail, durable: durable)
        elsif Core::InstallationOutput.taskToken && kind == Default::Command
            Core::InstallationOutput.signalTaskNotification(event: Default::Forward + status + " " + detail[0, 128])
        end
    rescue
        current.try &.warn
    end

    # Never serialise shell scripts, argument vectors, environment values or stdin.
    def self.run(command : String, args : Enumerable(String)? = nil, env : Process::Env = nil,
                 clear_env : Bool = false, shell : Bool = false, input : Process::Stdio = Process::Redirect::Close,
                 output : Process::Stdio = Process::Redirect::Close, error : Process::Stdio = Process::Redirect::Close,
                 chdir : String? = nil, storage : Bool = false)
        label = File.basename(command.split(' ', 2).first)

        unless Default::Tool.matches?(label)
            label = Default::Command
        end

        started = Time.instant

        event(kind: Default::Command, status: Default::Started, detail: label)
        options = {command: command, args: args, env: env, clear_env: clear_env, shell: shell,
                   input: input, output: output, error: error, chdir: chdir}
        result = if storage
                     ISM::Core::Operation.storage(**options.merge({detached: true}))
                 else
                     Process.run(**options)
                 end
        status = result.success? ? Default::Completed : Default::Failed
        duration = (Time.instant - started).total_milliseconds.to_i64

        event(kind: Default::Command, status: status, detail: "#{label} #{result} #{duration}ms")
        result
    rescue failure
        event(kind: Default::Command, status: Default::Failed, detail: failure.class.name)
        ISM::Error.propagate(failure)
    end
end
