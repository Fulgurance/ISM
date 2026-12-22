module ISM
    class CommandLine

        def synchronizePorts(progress : Core::PortProgress) : Array(String)
            ports = @ports.uniq { |port| port.name }

            results = Channel(Tuple(Int32, Bool)).new
            successful = Array(Bool).new(ports.size, false)

            if ports.any? { |port| port.localDirectory }
                ports.each_with_index do |port, index|
                    if port.localDirectory
                        progress.startPort(port)
                        successful[index] = port.synchronize
                        progress.complete(port, successful[index])
                    end
                end
            end

            nextPort = 0
            running = 0

            until nextPort == ports.size && running == 0
                while nextPort < ports.size && running < Default::SynchronizationWorkerLimit
                    port = ports[nextPort]

                    if !port.localDirectory
                        progress.startPort(port)
                        startPortSynchronization(port: port, index: nextPort, results: results)
                        running += 1
                    end

                    nextPort += 1
                end

                if running == 0
                    break
                end

                index, synchronized = results.receive
                progress.complete(ports[index], synchronized)
                successful[index] = synchronized
                running -= 1
            end

            synchronizedPorts = Array(String).new
            index = 0

            while index < ports.size
                if successful[index]
                    synchronizedPorts << ports[index].name
                end

                index += 1
            end

            return synchronizedPorts

            rescue exception
                progress.finish
                ISM::Error.report(exception)
        end

        # Starts one port sync and reports its outcome to the animation loop.
        # Example: a failed fetch still sends false so the next port can start.
        private def startPortSynchronization(port : ISM::Port, index : Int32, results : Channel(Tuple(Int32, Bool)))
            spawn do
                synchronized = false

                begin
                    synchronized = port.synchronize
                ensure
                    results.send({index, synchronized})
                end
            end
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

    end
end
