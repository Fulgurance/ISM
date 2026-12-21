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
            RegisterInstalledShells
        end

        Descriptor = "ISM_TASK_CONTROL_FD"
        Accepted = 0_u8

        def initialize(@socket : UNIXSocket)
            ISM::Error.guard do
                @socket.close_on_exec = true
                @socket.sync = true
            end
        end

        def self.connect
            descriptor = ENV.delete(Descriptor).not_nil!.to_i

            if descriptor < 3
                raise IO::Error.new("Invalid task control descriptor")
            end
            new(UNIXSocket.new(fd: descriptor))
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        def request(operation : Operation)
            @socket.write_byte(operation.value)
            unless @socket.read_byte == Accepted
                raise IO::Error.new("Installation manager rejected #{operation}")
            end
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        def close
            @socket.close
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        private def expect(operation : Operation, index : Int32, allowShells = false, &)
            value = @socket.read_byte

            if value.nil?
                raise IO::EOFError.new
            end
            # One optional request inside publication, followed by the mandatory close.
            if allowShells && value == Operation::RegisterInstalledShells.value
                yield Operation::RegisterInstalledShells, index
                @socket.write_byte(Accepted)
                value = @socket.read_byte

                if value.nil?
                    raise IO::EOFError.new
                end
            end
            unless value == operation.value
                raise IO::Error.new("Unexpected installation request for item #{index + 1}")
            end
            yield operation, index
            @socket.write_byte(Accepted)
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        def serve(count : Int32, kernelItems = Set(Int32).new, declarativeItems = Set(Int32).new,
                  offlinePasses = Set(Int32).new, &)
            unless count > 0
                raise ArgumentError.new("Empty installation plan")
            end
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
                    allowShells = expected.close_publication? && offlinePasses.includes?(index)
                    expect(expected, index, allowShells) { |operation, position| yield operation, position }
                end
            end
            expect(Operation::CheckKernel, count - 1) { |operation, position| yield operation, position }
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        ensure
            close
        end
    end
end
