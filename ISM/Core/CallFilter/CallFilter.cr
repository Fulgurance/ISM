module ISM::Core::CallFilter

    alias D = Default

    @[Link(ldflags: "-l:libseccomp.so.2")]
    lib Native
        struct Comparison
            argument : UInt32
            operation : Int32
            first : UInt64
            second : UInt64
        end

        fun init = seccomp_init(action : UInt32) : Void*
        fun release = seccomp_release(context : Void*)
        fun number = seccomp_syscall_resolve_name(name : UInt8*) : Int32
        fun rule = seccomp_rule_add_array(context : Void*, action : UInt32, call : Int32, count : UInt32, conditions : Comparison*) : Int32
        fun export = seccomp_export_bpf(context : Void*, fd : Int32) : Int32
    end

    private def self.rules(context, name, limits)
        number = Native.number(name)
        action = name == "clone3" ? D::Unsupported : D::Allow
        argument = 0_u32
        operation = D::Equal
        mask = 0_u64
        values = [0_u64]

        case name
        when "clone"
            operation = D::Mask
            mask = D::ForbiddenClone
        when "socket", "socketpair"
            values = [1_u64]
        when "mknod", "mknodat"
            argument = name == "mknod" ? 1_u32 : 2_u32
            operation = D::Mask
            mask = 0o170000_u64
            values = [0o010000_u64, 0o100000_u64]
        when "prctl"
            values = [1_u64, 2_u64, 3_u64, 15_u64, 16_u64, 23_u64, 38_u64, 39_u64, 40_u64, 0x53564d41_u64]
        when "mmap", "mprotect"
            argument = 2_u32
            operation = D::Mask
            mask = 6_u64
            values = [0_u64, 2_u64, 4_u64]
        else
            values.clear
        end

        unless limits.empty?
            if name == "mmap" || name == "mprotect"
                bits = limits.reduce(0_u64) { |sum, entry| sum | D::ProtectionBits[entry] }
                mask = 0xffffffff_u64
                values = (0_u64..5_u64).select { |value| value & bits == value && (value != 0 || limits.includes?("PROT_NONE")) }

                if values.empty?
                    raise IO::Error.new(D::Failed)
                end
            elsif !{"socket", "socketpair"}.includes?(name) || limits != ["AF_UNIX"]
                raise IO::Error.new(D::Failed)
            end
        end

        if number < 0
            raise IO::Error.new("#{D::Failed} (#{name})")
        end

        if values.empty?
            if Native.rule(context, action, number, 0_u32, Pointer(Native::Comparison).null) != 0
                raise IO::Error.new(D::Failed)
            end
        else
            values.each do |value|
                condition = Native::Comparison.new(argument: argument, operation: operation,
                    first: operation == D::Mask ? mask : value, second: operation == D::Mask ? value : 0_u64)

                if Native.rule(context, action, number, 1_u32, pointerof(condition)) != 0
                    raise IO::Error.new(D::Failed)
                end
            end
        end
    rescue failure
        ISM::Error.propagate(failure)
    end

    def self.program(calls : Array(String))
        context = Native.init(D::Terminate)

        if context.null?
            raise IO::Error.new(D::Failed)
        end

        begin
            # Bubblewrap reaps the namespace child under the same filter.
            (calls + %w(exit exit_group wait4)).uniq.each do |entry|
                name, _, limits = entry.partition(':')

                unless D::Commands.includes?(name)
                    raise ArgumentError.new(D::Failed)
                end

                rules(context: context, name: name, limits: limits.split(',', remove_empty: true))
            end

            flags = ISM::CommandLine::Default::CommandFile::CloseOnExec | ISM::CommandLine::Default::CommandFile::AllowSealing
            fd = LibC.createCommandFile(D::Memfd, flags)

            if fd < 0
                raise IO::Error.new(D::Failed)
            end

            file = IO::FileDescriptor.new(fd)

            if fd < 3 || Native.export(context, fd) != 0 || LibC.lseek(fd, 0, 0) != 0 ||
               LibC.fcntl(fd, ISM::CommandLine::Default::CommandFile::AddSeals, ISM::CommandLine::Default::CommandFile::SealWriteGrowShrinkAndSeals).negative?
                file.close
                raise IO::Error.new(D::Failed)
            end

            file
        ensure
            Native.release(context)
        end
    rescue failure
        ISM::Error.propagate(failure)
    end

    def self.authorised(grants : String, key : String)
        if grants.empty?
            return D::Commands
        end

        Grants.from_json(grants)[key]? || raise IO::Error.new(D::Denied % key)
    rescue failure
        ISM::Error.propagate(failure)
    end

    def self.attach(arguments, calls)
        file = program(calls: calls)

        arguments.concat([D::Parameter, file.fd.to_s])
        file.close_on_exec = false
        file
    rescue failure
        ISM::Error.propagate(failure)
    end

    def self.available?
        {% if flag?(:x86_64) && flag?(:linux) %}
            arguments = Worker::Default::Command.dup
            file = attach(arguments: arguments, calls: D::Commands)

            begin
                arguments.concat(%w(--ro-bind / / --chdir / -- /usr/bin/true))
                status = Process.run(command: Worker::Default::Launcher, args: arguments, output: :close, error: :close)

                unless status.success?
                    raise IO::Error.new(D::Failed)
                end

                true
            ensure
                file.close
            end
        {% else %}
            false
        {% end %}
    rescue failure
        ISM::Error.propagate(failure)
    end

end
