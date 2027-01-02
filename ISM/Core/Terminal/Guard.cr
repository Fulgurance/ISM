module ISM::Core::Terminal

    lib Tty

        struct Event
            fd : Int32
            events : Int16
            revents : Int16
        end

        fun wait = poll(event : Event*, count : UInt64, timeout : Int32) : Int32

        struct Filter
            length : UInt16
            program : UInt8*
        end

        fun foreground = tcgetpgrp(fd : Int32) : Int32
        fun session = tcgetsid(fd : Int32) : Int32
        fun group = getpgrp : Int32
        fun detach = setpgid(pid : Int32, group : Int32) : Int32
        fun closeRest = close_range(low : UInt32, high : UInt32, flags : Int32) : Int32
    end

    class Guard

        alias D = ISM::Core::Terminal::Default
        alias F = ISM::Core::CallFilter::Native
        alias Rules = ISM::Core::CallFilter::Default

        @original = LibC::Termios.new
        @expected = LibC::Termios.new
        @terminal = STDIN.fd
        @owner = -1
        @session = -1
        @pid = -1
        @channel = -1
        @armed = false

        private def instructions
            context = F.init(Rules::Terminate)

            if context.null?
                raise IO::Error.new(D::UnsafeInput)
            end

            %w(exit exit_group read write ioctl).each do |name|
                number = F.number(name)
                checks = StaticArray(F::Comparison, 2).new(F::Comparison.new)
                count = name.starts_with?("exit") ? 0 : (name == "ioctl" ? 2 : 1)

                checks[0] = F::Comparison.new(argument: 0_u32, operation: Rules::Equal.to_u32, first: name == "ioctl" ? 0_u64 : 1_u64)

                (name == "ioctl" ? D::Requests : [0_u64]).each do |request|
                    checks[1] = F::Comparison.new(argument: 1_u32, operation: Rules::Equal.to_u32, first: request)

                    if number < 0 || F.rule(context, Rules::Allow, number, count.to_u32, checks.to_unsafe) != 0
                        raise IO::Error.new(D::UnsafeInput)
                    end
                end
            end

            fd = LibC.createCommandFile(D::GuardFilter, ISM::CommandLine::Default::CommandFile::CloseOnExec)

            if fd < 0
                raise IO::Error.new(D::UnsafeInput)
            end

            file = IO::FileDescriptor.new(fd: fd)

            unless F.export(context, fd) == 0 && LibC.lseek(fd, 0, 0) == 0
                raise IO::Error.new(D::UnsafeInput)
            end

            file.gets_to_end.to_slice.dup
        rescue failure
            ISM::Error.propagate(failure)
        ensure
            file.try(&.close)

            if context && !context.null?
                F.release(context)
            end
        end

        private def same(a, b)
            a.c_lflag == b.c_lflag && a.c_iflag == b.c_iflag && a.c_oflag == b.c_oflag &&
                a.c_cflag == b.c_cflag && a.c_line == b.c_line && a.c_cc == b.c_cc &&
                a.c_ispeed == b.c_ispeed && a.c_ospeed == b.c_ospeed
        rescue failure
            ISM::Error.propagate(failure)
        end

        private def owns
            Tty.foreground(@terminal) == @owner && Tty.session(@terminal) == @session
        rescue failure
            ISM::Error.propagate(failure)
        end

        # Only descriptor 1 carries protocol bytes. The filter permits no reads from the terminal.
        private def child(socket, filter, privileged)
            if Tty.detach(0, 0) != 0 || LibC.dup2(@terminal, 0) != 0 || LibC.dup2(socket, 1) != 1 || Tty.closeRest(2_u32, UInt32::MAX, 0) != 0
                LibC._exit(1)
            end

            @terminal = 0

            if privileged
                id = ISM::Core::Security::Default::Id.to_u32

                if LibC.clearGroups(0, nil) != 0 || LibC.setresgid(id, id, id) != 0 || LibC.setresuid(id, id, id) != 0
                    LibC._exit(1)
                end
            end

            unless LibC.setresgid(LibC.getegid, LibC.getegid, LibC.getegid) == 0 &&
                   LibC.setresuid(LibC.geteuid, LibC.geteuid, LibC.geteuid) == 0 && LibC.restrictExec(4, 0, 0, 0, 0) == 0 && LibC.restrictExec(38, 1, 0, 0, 0) == 0 && LibC.restrictExec(22, 2, pointerof(filter).address, 0, 0) == 0
                LibC._exit(1)
            end

            byte = 1_u8
            actual = LibC::Termios.new

            unless owns && LibC.tcgetattr(@terminal, pointerof(actual)) == 0 && same(a: actual, b: @original) && LibC.write(1, pointerof(byte), 1) == 1
                LibC._exit(1)
            end

            if LibC.read(1, pointerof(byte), 1) != 1 && owns && LibC.tcgetattr(@terminal, pointerof(actual)) == 0 && same(a: actual, b: @expected)
                if LibC.tcsetattr(@terminal, LibC::TCSAFLUSH, pointerof(@original)) != 0
                    LibC._exit(1)
                end
            end

            LibC._exit(0)
        rescue
            LibC._exit(1)
        end

        def start
            @owner = Tty.group
            @session = Tty.session(@terminal)

            unless @session > 0 && owns && LibC.tcgetattr(@terminal, pointerof(@original)) == 0
                raise IO::Error.new(D::UnsafeInput)
            end

            @expected = @original

            LibC.cfmakeraw(pointerof(@expected))

            code = instructions
            filter = Tty::Filter.new(length: (code.size // 8).to_u16, program: code.to_unsafe)
            pair = StaticArray(Int32, 2).new(-1)
            privileged = LibC.geteuid == 0
            block = LibC::SigsetT.new
            saved = LibC::SigsetT.new

            unless LibC.sigfillset(pointerof(block)) == 0 && LibC.socketpair(1, D::Channel, 0, pair) == 0
                raise IO::Error.new(D::UnsafeInput)
            end

            @channel = pair[0]

            begin
                unless @channel >= 3 && pair[1] >= 3
                    raise IO::Error.new(D::UnsafeInput)
                end

                if LibC.pthread_sigmask(LibC::SIG_SETMASK, pointerof(block), pointerof(saved)) != 0
                    raise IO::Error.new(D::UnsafeInput)
                end

                @pid = LibC.fork

                if @pid == 0
                    child(socket: pair[1], filter: filter, privileged: privileged)
                end
            ensure
                LibC.pthread_sigmask(LibC::SIG_SETMASK, pointerof(saved), nil)
                LibC.close(pair[1])
            end

            ready = 0_u8
            actual = LibC::Termios.new

            event = Tty::Event.new(fd: @channel, events: 1_i16)

            if @pid < 0 || Tty.wait(pointerof(event), 1, D::GuardTimeout) != 1 || event.revents != 1 || LibC.read(@channel, pointerof(ready), 1) != 1 || ready != 1 || !owns ||
               LibC.tcgetattr(@terminal, pointerof(actual)) != 0 || !same(a: actual, b: @original)
                raise IO::Error.new(D::UnsafeInput)
            end

            @armed = true

            unless LibC.tcsetattr(@terminal, LibC::TCSAFLUSH, pointerof(@expected)) == 0 &&
                   LibC.tcgetattr(@terminal, pointerof(actual)) == 0 && same(a: actual, b: @expected) && owns &&
                   Tty.wait(pointerof(event), 1, 0) == 0
                raise IO::Error.new(D::UnsafeInput)
            end
        rescue failure
            ISM::Error.propagate(failure)
        end

        def finish
            if @armed
                actual = LibC::Termios.new

                unless owns && LibC.tcgetattr(@terminal, pointerof(actual)) == 0 && same(a: actual, b: @expected) &&
                       LibC.tcsetattr(@terminal, LibC::TCSAFLUSH, pointerof(@original)) == 0
                    raise IO::Error.new(D::UnsafeInput)
                end

                unless LibC.tcgetattr(@terminal, pointerof(actual)) == 0 && same(a: actual, b: @original)
                    raise IO::Error.new(D::UnsafeInput)
                end

                @armed = false
            end
        rescue failure
            ISM::Error.propagate(failure)
        ensure
            if @channel >= 0
                LibC.close(@channel)
                @channel = -1
            end

            if @pid > 0
                status = 0
                pid = @pid
                @pid = -1

                while LibC.waitpid(pid, pointerof(status), 0) < 0
                    unless Errno.value == Errno::EINTR
                        raise IO::Error.new(D::UnsafeInput)
                    end
                end

                unless status == 0
                    raise IO::Error.new(D::UnsafeInput)
                end
            end
        end
    end
end
