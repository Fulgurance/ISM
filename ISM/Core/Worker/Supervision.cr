class ISM::Core::Worker

    # The monitor reports child creation and termination separately. Never accept
    # a successful launcher exit without its matching completion record.
    def self.supervise(key : String, executable : String, arguments : Array(String), input, output, error, filtered : Bool)
        reader, writer = IO.pipe
        index = executable == Default::Launcher ? 0 : arguments.index!(Default::Launcher) + 1

        arguments.insert(index, writer.fd.to_s)
        arguments.insert(index, Default::Status)
        writer.close_on_exec = false

        begin
            status = ISM::Log.run(command: executable, args: arguments, shell: false, clear_env: true,
                                  env: TaskWorkspace::Default::Environment, input: input, output: output, error: error)
        ensure
            writer.close
        end

        if filtered && (status.exit_code == CallFilter::Default::BlockedStatus || status.exit_signal? == Signal::SYS)
            raise IO::Error.new(CallFilter::Default::Blocked % key)
        end

        if status.success?
            records = reader.gets_to_end.lines

            unless records.size == 2 && JSON.parse(records.first)["child-pid"].as_i > 0 && JSON.parse(records.last)["exit-code"].as_i == 0
                raise IO::Error.new(Default::Incomplete % key)
            end
        end

        status
    rescue failure : JSON::ParseException | KeyError | TypeCastError
        raise IO::Error.new(Default::Incomplete % key, cause: failure)
    rescue failure
        ISM::Error.propagate(failure)
    ensure
        reader.try &.close
        writer.try &.close
    end

end
