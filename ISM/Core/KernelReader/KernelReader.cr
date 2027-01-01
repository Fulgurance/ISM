module ISM::Core::KernelReader

    # Keep the image descriptor pinned from authentication through extraction.
    def self.extract(input : IO::FileDescriptor, running = false)
        binary = TaskProgram.open(name: TaskProgram::Default::KernelReader)

        begin
            arguments = Worker::Default::InventoryLaunch + [binary.fd.to_s, Worker::Default::Program]

            Worker::Default::Libraries.each do |directory|
                if Dir.exists?(directory)
                    arguments.concat(["--ro-bind", directory, directory])
                end
            end

            arguments.concat(["--", Worker::Default::Program])

            if running
                arguments << Default::Running
            end

            binary.close_on_exec = false
            task = ISM::Core::Operation.launch(command: Worker::Default::Launcher, args: arguments, clear_env: true,
                               input: input, output: Process::Redirect::Pipe, error: Process::Redirect::Inherit)

            begin
                output = IO::Memory.new

                IO.copy(task.output, output, Default::Limit + 1)

                if output.size > Default::Limit
                    raise IO::Error.new(Default::Failed)
                end

                status = task.wait

                if status.success? && output.size > 0
                    return output.to_s
                end

                if !running && output.size.zero? && status.normal_exit?
                    case status.exit_code
                    when Default::Missing
                        return nil
                    when Default::Unsupported
                        raise IO::Error.new(Default::Unknown)
                    end
                end

                raise IO::Error.new(Default::Failed)
            ensure
                task.output.close

                unless task.terminated?
                    task.signal(Signal::KILL)
                    task.wait
                end
            end
        ensure
            binary.close
        end
    rescue failure
        ISM::Error.propagate(failure)
    end
end
