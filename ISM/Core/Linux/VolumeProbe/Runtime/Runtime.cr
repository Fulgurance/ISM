require "../Default/Default"

module ISM::Core::Linux::VolumeProbe::Runtime

    alias D = Default

    @[Link(ldflags: "-l:libblkid.so.1 -l:libseccomp.so.2")]
    lib Native

        struct Comparison
            argument : UInt32
            operator : Int32
            value : UInt64
            second : UInt64
        end

        fun seccomp_init(action : UInt32) : Void*
        fun seccomp_rule_add_array(ctx : Void*, action : UInt32, syscall : Int32, count : UInt32, args : Comparison*) : Int32
        fun seccomp_load(ctx : Void*) : Int32
        fun seccomp_syscall_resolve_name(name : UInt8*) : Int32
        fun alarm(seconds : UInt32) : UInt32
        fun setrlimit(resource : Int32, values : UInt64*) : Int32
        fun blkid_new_probe : Void*
        fun blkid_probe_set_device(probe : Void*, fd : Int32, offset : Int64, size : Int64) : Int32
        fun blkid_probe_set_superblocks_flags(probe : Void*, flags : Int32) : Int32
        fun blkid_probe_enable_partitions(probe : Void*, flag : Int32) : Int32
        fun blkid_do_safeprobe(probe : Void*) : Int32
        fun blkid_probe_lookup_value(probe : Void*, key : UInt8*, value : UInt8**, length : LibC::SizeT*) : Int32
        fun blkid_free_probe(probe : Void*)
        fun blkid_get_library_version(version : UInt8**, date : UInt8**) : Int32
    end

    private def self.restrict
        memory = StaticArray[D::Limit, D::Limit]
        cpu = StaticArray[D::Seconds.to_u64, D::Seconds.to_u64]
        context = Native.seccomp_init(D::Deny)

        if context.null? || Native.setrlimit(9, memory) != 0 || Native.setrlimit(0, cpu) != 0
            return false
        end

        Native.alarm(D::Seconds)

        D::Calls.each do |name|
            number = Native.seccomp_syscall_resolve_name(name)

            if number < 0 || Native.seccomp_rule_add_array(context, D::Allow, number, 0, nil) != 0
                return false
            end
        end

        ioctl = Native.seccomp_syscall_resolve_name("ioctl")

        D::Requests.each do |request|
            checks = StaticArray[Native::Comparison.new(argument: 0_u32, operator: 4, value: 0_u64),
                                 Native::Comparison.new(argument: 1_u32, operator: 4, value: request)]

            if ioctl < 0 || Native.seccomp_rule_add_array(context, D::Allow, ioctl, 2, checks) != 0
                return false
            end
        end

        Native.seccomp_load(context) == 0
    rescue failure
        false
    end

    private def self.value(probe, field)
        if Native.blkid_probe_lookup_value(probe, field, out data, out length) != 0
            return ""
        end

        unless length.in?(1..129) && !data.null?
            raise IO::Error.new(field)
        end

        text = String.new(data, length.to_i).rchop('\0')

        unless text.matches?(D::Value)
            raise IO::Error.new(field)
        end

        text
    rescue failure
        raise failure
    end

    def self.run
        unless restrict && Native.blkid_get_library_version(out version, nil) > 0 && !version.null?
            return false
        end

        parts = String.new(version).split('.')

        unless parts[0] == "2" && parts[1].to_i >= 41
            return false
        end

        if ARGV == [D::Ready]
            STDOUT.print(D::Ready)
            return true
        end

        probe = Native.blkid_new_probe

        if probe.null?
            return false
        end

        begin
            unless Native.blkid_probe_set_device(probe, STDIN.fd, 0, 0) == 0 &&
                   Native.blkid_probe_set_superblocks_flags(probe, D::Superblocks) == 0 &&
                   Native.blkid_probe_enable_partitions(probe, 1) == 0 && Native.blkid_do_safeprobe(probe) == 0
                return false
            end

            result = {D::Type, D::Identifier, D::Size, D::Table}.map { |field| value(probe: probe, field: field) }

            STDOUT.print(result.join('|'))
            true
        ensure
            Native.blkid_free_probe(probe)
        end
    rescue failure
        false
    end
end

exit(ISM::Core::Linux::VolumeProbe::Runtime.run ? 0 : 1)
