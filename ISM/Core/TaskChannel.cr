module ISM::Core
    # Only operation codes cross this channel. The parent selects the package and paths.
    class TaskChannel
        enum Operation : UInt8
            Prepare = 1
            BeginInstallation
            OpenPublication
            ClosePublication
            Clean
            Complete
            CheckKernel
            InstallKernel
            RegisterSoftware
        end

        Descriptor = "ISM_TASK_CONTROL_FD"
        Accepted = 0_u8

        def initialize(@socket : UNIXSocket)
            @socket.close_on_exec = true
            @socket.sync = true
        end

        def self.connect
            descriptor = ENV.delete(Descriptor).not_nil!.to_i
            raise IO::Error.new("Invalid task control descriptor") if descriptor < 3
            new(UNIXSocket.new(fd: descriptor))
        end

        def request(operation : Operation)
            @socket.write_byte(operation.value)
            unless @socket.read_byte == Accepted
                raise IO::Error.new("Installation manager rejected #{operation}")
            end
        end

        def close
            @socket.close
        end

        private def expect(operation : Operation, index : Int32, &)
            value = @socket.read_byte
            raise IO::EOFError.new if value.nil?
            unless value == operation.value
                raise IO::Error.new("Unexpected installation request for item #{index + 1}")
            end
            yield operation, index
            @socket.write_byte(Accepted)
        end

        def serve(count : Int32, kernelItems = Set(Int32).new, declarativeItems = Set(Int32).new, &)
            raise ArgumentError.new("Empty installation plan") unless count > 0
            count.times do |index|
                if declarativeItems.includes?(index)
                    {Operation::BeginInstallation, Operation::RegisterSoftware, Operation::Complete}.each do |expected|
                        expect(expected, index) { |operation, position| yield operation, position }
                    end
                    next
                end
                {Operation::Prepare, Operation::BeginInstallation,
                 Operation::OpenPublication, Operation::ClosePublication, Operation::Clean, Operation::Complete}.each do |expected|
                    if expected.close_publication? && kernelItems.includes?(index)
                        expect(Operation::InstallKernel, index) { |operation, position| yield operation, position }
                    end
                    expect(expected, index) { |operation, position| yield operation, position }
                end
            end
            expect(Operation::CheckKernel, count - 1) { |operation, position| yield operation, position }
        ensure
            close
        end
    end
end
