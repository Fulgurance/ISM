module ISM::Core::Terminal

    @@activeGuard : Guard? = nil

    def self.active?
        !@@activeGuard.nil?
    rescue failure
        ISM::Error.propagate(failure)
    end

    def self.restore
        guard = @@activeGuard

        guard.try(&.finish)
    rescue failure
        ISM::Error.propagate(failure)
    ensure
        @@activeGuard = nil
    end

    def self.interactive(&)
        unless STDIN.tty? && !@@activeGuard
            raise IO::Error.new(Default::UnsafeInput)
        end

        buffering = STDIN.read_buffering?
        guard = Guard.new
        @@activeGuard = guard

        STDIN.read_buffering = false
        guard.start
        yield STDIN
    rescue failure
        ISM::Error.propagate(failure)
    ensure
        if guard && @@activeGuard.try(&.same?(guard))
            STDIN.read_buffering = !!buffering
            restore
        end
    end

    def self.secret(label, configuration = false)
        previous = ISM::Log.hidden
        ISM::Log.hidden = true
        limit = configuration ? Default::ConfigLimit : Default::SecretLimit

        loop do
            secret = ISM::Core::Memory::Secret.new(size: limit)
            length = 0
            suspend = false

            begin
                unless secret.locked
                    ISM::Storage::View.ask(text: Default::ConfirmUnlocked, warning: true)

                    unless STDIN.tty? && Ism.getUserAgreement
                        raise ArgumentError.new(Default::CancelInput)
                    end
                end

                interactive do |tty|
                    STDOUT.print(configuration ? label : "    #{label.ljust(23)}")
                    STDOUT.flush

                    secret.access(write: true) do |bytes|
                        loop do
                            key = tty.read_byte

                            case key
                            when nil, 3, 4, 27
                                raise ArgumentError.new(Default::CancelInput)
                            when 10, 13
                                break
                            when 26
                                suspend = true
                                break
                            when 8, 127
                                if length > 0
                                    length -= 1
                                    bytes[length] = 0_u8
                                end
                            else
                                unless length < limit && (key.in?(32..126) || (configuration && key >= 128))
                                    raise ArgumentError.new(Default::BadInput)
                                end

                                bytes[length] = key
                                length += 1
                            end
                        end
                    end
                end

                unless suspend
                    secret.shorten(length: length)
                    return secret
                end
            rescue failure
                secret.close
                ISM::Error.propagate(failure)
            ensure
                STDOUT.puts
            end

            secret.close
            Process.signal(Signal::STOP, Process.pid)
        end
    rescue failure
        ISM::Error.propagate(failure)
    ensure
        ISM::Log.hidden = previous || false
    end
end
