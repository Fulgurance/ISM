module ISM

    class CommandLine

        def synchronizePorts : Array(String)
            ports = @ports.uniq { |port| port.name }
            results = Channel(Tuple(Int32, Bool)).new
            successful = Array(Bool).new(ports.size, false)
            if ports.any? { |port| port.localDirectory }
                cleanCalculationAnimation

                ports.each_with_index do |port, index|
                    if port.localDirectory
                        successful[index] = port.synchronize
                    end
                end
            end

            nextPort = 0
            running = 0

            until nextPort == ports.size && running == 0
                while nextPort < ports.size && running < Default::SynchronizationWorkerLimit
                    port = ports[nextPort]

                    if !port.localDirectory
                        startPortSynchronization(port: port, index: nextPort, results: results)
                        running += 1
                    end

                    nextPort += 1
                end

                if running == 0
                    break
                end

                playCalculationAnimation(Default::SynchronizationWaitingText)

                select
                when result = results.receive
                    index, synchronized = result
                    successful[index] = synchronized
                    running -= 1
                when timeout(50.milliseconds)
                end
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
                ISM::Error.show(className: "ISM::CommandLine",
                                functionName: "synchronizePorts",
                                errorTitle: "Execution failure",
                                error: "Failed to execute the function",
                                exception: exception)
            ensure
                cleanCalculationAnimation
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
        end

    end

end
