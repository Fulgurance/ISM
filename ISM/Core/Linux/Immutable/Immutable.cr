module ISM::Core::Linux::Immutable

    private def self.flags(file)
        value = 0

        if LibC.deviceControl(fd: file.fd, request: Default::Get, argument: pointerof(value)).negative?
            raise IO::Error.from_errno(Default::Unavailable)
        end

        value
    rescue failure
        ISM::Error.propagate(failure)
    end

    def self.enabled?(file)
        (flags(file: file) & Default::Flag) != 0
    rescue failure
        ISM::Error.propagate(failure)
    end

    def self.change(file, enabled : Bool)
        previous = flags(file: file)
        requested = enabled ? previous | Default::Flag : previous & ~Default::Flag

        if previous != requested
            if LibC.deviceControl(fd: file.fd, request: Default::Set, argument: pointerof(requested)).negative?
                raise IO::Error.from_errno(Default::Unavailable)
            end

            unless enabled?(file: file) == enabled
                raise IO::Error.new(Default::Unavailable)
            end

            file.fsync
        end
    rescue failure
        ISM::Error.propagate(failure)
    end

    def self.supported?(directory : String)
        path = File.join(directory, Default::Probe + Random::Secure.hex(16))

        Dir.mkdir(path: path, mode: 0o700)

        begin
            sample = File.join(path, Default::Probe)

            File.open(filename: sample, mode: "w") { |file| file.print(Default::Probe) }

            [sample, path].each do |name|
                File.open(filename: name) do |file|
                    available = true

                    begin
                        change(file: file, enabled: true)
                    rescue error : IO::Error
                        if {Errno::EOPNOTSUPP, Errno::ENOTTY}.includes?(error.os_error)
                            available = false
                            return false
                        end

                        raise error
                    ensure
                        if available && enabled?(file: file)
                            change(file: file, enabled: false)
                        end
                    end
                end
            end

            true
        ensure
            FileUtils.rm_r(path: path)
        end
    rescue failure
        ISM::Error.propagate(failure)
    end
end
