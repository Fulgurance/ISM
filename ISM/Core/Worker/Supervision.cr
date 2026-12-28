class ISM::Core::Worker

    # The monitor reports child creation and termination separately. Never accept
    # a successful launcher exit without its matching completion record.
    def self.supervise(key : String, executable : String, arguments : Array(String), input, output, error, filtered : Bool, owner : Software? = nil)
        reader, writer = IO.pipe
        index = executable == Default::Launcher ? 0 : arguments.index!(Default::Launcher) + 1

        arguments.insert(index, writer.fd.to_s)
        arguments.insert(index, Default::Status)
        writer.close_on_exec = false

        begin
            backend = Ism.measurementBackend

            if backend.empty? && Ism.buildSettings.compilationMeasurement != Security::Policy::Default::Off
                backend = Measurement.resolve(state: Ism.buildSettings.compilationMeasurement)
            end

            if backend.empty?
                status = ISM::Log.run(command: executable, args: arguments, shell: false, clear_env: true,
                                      env: TaskWorkspace::Default::Environment, input: input, output: output, error: error)
            else
                status, counters = Measurement.collect(backend: backend, executable: executable, arguments: arguments,
                                                       input: input, output: output, error: error)

                if status.exit_signal? || status.exit_code.in?(125, 126)
                    raise IO::Error.new(Measurement::Default::Failed)
                end
            end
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

            if counters
                Measurement.record(owner: owner, key: key, backend: backend, counters: counters)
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
