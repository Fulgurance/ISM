class ISM::Core::Worker

    def self.inventory(path : String, operation = System.cpu_count.clamp(1, 4).to_s, allowed = [] of String, destination : String? = nil, input : IO? = nil, output : IO? = nil)
        binary = TaskProgram.open(name: TaskProgram::Default::Inventory)

        begin
            arguments = Default::InventoryLaunch + [binary.fd.to_s, Default::Program]

            Default::Libraries.each do |directory|
                if Dir.exists?(directory)
                    arguments.concat(["--ro-bind", directory, directory])
                end
            end

            result = IO::Memory.new
            mount = operation == "restore" ? "--bind" : "--ro-bind"

            if destination
                arguments.concat(["--bind", destination, "/copy"])
            end

            arguments.concat([mount, path, "/tree", "--chdir", destination ? "/copy" : "/tree", "--", Default::Program, operation]).concat(allowed)
            binary.close_on_exec = false
            status = ISM::Core::Operation.launch(command: Default::Launcher, args: arguments, clear_env: true, input: input || Process::Redirect::Close,
                                 output: output || result, error: Process::Redirect::Inherit).wait

            unless status.success?
                raise IO::Error.new(Default::Failed % operation)
            end

            if !destination && !output && !input && !result.to_s.matches?(/\A[0-9a-f]{128} [0-9a-f]{128} \d+ \d+\n\z/)
                raise IO::Error.new(Default::Invalid)
            end

            result.to_s.strip
        ensure
            binary.close
        end
    rescue failure
        ISM::Error.propagate(failure)
    end

end
