require "../Default/Default"

module ISM::Core::Linux::VolumeProbe::Runtime

    alias D = Default

    @[Link(ldflags: "-l:libfdisk.so.1 -l:libblkid.so.1 -l:libseccomp.so.2")]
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
        fun fdisk_new_context : Void*
        fun fdisk_get_disklabel_id(c : Void*, s : UInt8**) : Int32
        fun fdisk_get_partitions(c : Void*, t : Void**) : Int32
        fun fdisk_table_get_nents(t : Void*) : LibC::SizeT
        fun fdisk_table_get_partition(t : Void*, i : LibC::SizeT) : Void*
        fun fdisk_partition_get_uuid(p : Void*) : UInt8*
        fun fdisk_partition_get_start(p : Void*) : UInt64
        fun fdisk_partition_get_size(p : Void*) : UInt64
        fun fdisk_assign_device_by_fd(context : Void*, fd : Int32, name : UInt8*, readonly : Int32) : Int32
        fun fdisk_partition_get_type(partition : Void*) : Void*
        fun fdisk_parttype_get_string(kind : Void*) : UInt8*
        fun fdisk_is_labeltype(context : Void*, kind : Int32) : Int32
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

    private def self.restrict(descriptors)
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

        descriptors.each do |descriptor|
            D::Requests.each do |request|
                checks = StaticArray[Native::Comparison.new(argument: 0_u32, operator: 4, value: descriptor.to_u64),
                                     Native::Comparison.new(argument: 1_u32, operator: 4, value: request)]

                if ioctl < 0 || Native.seccomp_rule_add_array(context, D::Allow, ioctl, 2, checks) != 0
                    return false
                end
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

    private def self.layout
        context = Native.fdisk_new_context
        table = Pointer(Void).null
        id = Pointer(UInt8).null

        if context.null? || Native.fdisk_assign_device_by_fd(context, STDIN.fd, "/disk", 1) != 0 ||
           Native.fdisk_get_disklabel_id(context, pointerof(id)) != 0 || id.null? ||
           Native.fdisk_get_partitions(context, pointerof(table)) != 0 || table.null?
            return false
        end

        count = Native.fdisk_table_get_nents(table)
        rows = [String.new(id).downcase]

        unless count.in?(1..D::Partitions)
            return false
        end

        count.times do |i|
            item = Native.fdisk_table_get_partition(table, i)

            if item.null?
                return false
            end

            uuid = Native.fdisk_partition_get_uuid(item)
            kind = Native.fdisk_partition_get_type(item)

            if uuid.null? || kind.null?
                return false
            end

            type = Native.fdisk_parttype_get_string(kind)

            if type.null?
                return false
            end

            rows << "#{String.new(uuid).downcase}|#{String.new(type).downcase}|#{Native.fdisk_partition_get_start(item)}|#{Native.fdisk_partition_get_size(item)}"
        end

        STDOUT.print(rows.join("\n"))
        true
    rescue failure
        false
    end

    def self.run
        descriptors = [STDIN.fd]

        if ARGV.size == 1 && !ARGV.first.in?(D::Ready, D::Layout)
            count = ARGV.first.to_i

            unless count.in?(1..D::Batch)
                return false
            end

            descriptors = Array.new(count) { ISM::Core::Linux::VolumeProbe.transfer(socket: STDIN.fd, descriptor: nil) }
        end

        unless restrict(descriptors: descriptors) && Native.blkid_get_library_version(out version, nil) > 0 && !version.null?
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

        if ARGV == [D::Layout]
            return layout
        end

        rows = [] of String

        descriptors.each do |descriptor|
            unless probeDevice(descriptor: descriptor, rows: rows)
                return false
            end
        end

        STDOUT.print(rows.join("\n"))
        true
    rescue failure
        false
    end

    private def self.probeDevice(descriptor, rows)
        probe = Native.blkid_new_probe

        if probe.null?
            return false
        end

        begin
            unless Native.blkid_probe_set_device(probe, descriptor, 0, 0) == 0 &&
                   Native.blkid_probe_set_superblocks_flags(probe, D::Superblocks) == 0 &&
                   Native.blkid_probe_enable_partitions(probe, 1) == 0 && Native.blkid_do_safeprobe(probe) == 0
                return false
            end

            result = {D::Type, D::Identifier, D::Size, D::Table}.map { |field| value(probe: probe, field: field) }

            rows << result.join('|')
            true
        ensure
            Native.blkid_free_probe(probe)
        end
    rescue failure
        false
    end
end

exit(ISM::Core::Linux::VolumeProbe::Runtime.run ? 0 : 1)
