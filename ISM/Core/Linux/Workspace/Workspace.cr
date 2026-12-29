module ISM::Core::Linux::Workspace

    alias Policy = Security::Policy::Default

    def self.subvolume(path : String, request : UInt64, source : File? = nil)
        name = File.basename(path)
        data = Bytes.new(Default::RequestSize)
        offset = Default::NameOffset

        unless name.matches?(Software::Default::EntryPattern)
            raise ArgumentError.new(Default::Failed)
        end

        if source
            IO::ByteFormat::SystemEndian.encode(source.fd.to_i64, data)
        end

        data[offset, name.bytesize].copy_from(name.to_slice)

        File.open(filename: File.dirname(path)) do |parent|
            if LibC.deviceControl(fd: parent.fd, request: request, argument: data.to_unsafe).negative?
                reason = Errno.value

                if {Errno::ENOTTY, Errno::EOPNOTSUPP, Errno::ENOSYS}.includes?(reason)
                    return false
                end

                raise IO::Error.new("#{Default::Failed} (#{reason})")
            end
        end

        true
    rescue failure
        ISM::Error.propagate(failure)
    end

    def self.copy(source : String, destination : String, settings, snapshot : Bool)
        reference = Worker.inventory(path: source)
        rules = Security::Resolution.parse(data: settings.fallbackRules)

        decision = Security::Resolution.resolve(name: Policy::Workspace, state: settings.workspaceIntegrity, rules: rules) do |method|
            if method == Policy::Snapshot
                unless snapshot && File.open(filename: source) { |file| subvolume(path: destination, request: Default::Snapshot, source: file) }
                    next Default::Unsupported
                end
            else
                if method == Policy::Clone && !cloneSupported?(parent: File.dirname(destination))
                    next Default::Unsupported
                end

                Dir.mkdir(path: destination, mode: 0o700)
                Worker.inventory(path: source, operation: method == Policy::Clone ? "clone" : "full", destination: destination)
            end

            nil
        end

        unless Worker.inventory(path: destination) == reference
            raise IO::Error.new(Default::Invalid)
        end

        decision.selected.name
    rescue failure
        ISM::Error.propagate(failure)
    end

    private def self.cloneSupported?(parent)
        File.tempfile(prefix: "input", suffix: nil, dir: parent) do |input|
            input.print("ISM")
            input.flush

            File.tempfile(prefix: "output", suffix: nil, dir: parent) do |output|
                if LibC.deviceControl(fd: output.fd, request: 0x40049409_u64, argument: Pointer(Void).new(input.fd.to_u64)).negative?
                    reason = Errno.value

                    if {Errno::ENOTTY, Errno::EOPNOTSUPP, Errno::ENOSYS, Errno::EXDEV}.includes?(reason)
                        return false
                    end

                    raise IO::Error.new("#{Default::Failed} (#{reason})")
                end
            end
        end

        true
    rescue failure
        ISM::Error.propagate(failure)
    end

end
