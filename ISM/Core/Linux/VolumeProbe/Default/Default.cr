require "c/sys/socket"

module ISM::Core::Linux::VolumeProbe::Default

    Failure = "Cannot verify storage metadata for %s. Check the device, Libblkid 2.41 or newer and isolated task support."
    Missing = "Storage inspection requires 14 exclusive subordinate IDs for ism in /etc/subuid and /etc/subgid"
    Range = 14
    Capacity = 0x80081272_u64
    Superblocks = 0x86a
    Layout = "layout"
    Partitions = 128
    LayoutLimit = 16384
    Batch = 8
    Duplicate = 1030
    Maximum = 512
    Type = "TYPE"
    Identifier = "UUID"
    Size = "FSSIZE"
    Table = "PTTYPE"
    Partition = "gpt"
    FileSystems = %w(ext4 btrfs vfat)
    Value = /\A[0-9A-Za-z._+-]{0,128}\z/
    Ready = "ready"
    Calls = %w(read pread64 write close exit exit_group brk mmap munmap mprotect madvise futex clock_gettime rt_sigreturn rt_sigprocmask getpid gettid sched_yield fstat newfstatat lseek fcntl)
    Requests = {Capacity, 0x1268_u64, 0x1260_u64, 0x1278_u64, 0x1279_u64, 0x127b_u64}
    Limit = 512_u64 * 1024 * 1024
    Seconds = 10_u32
    Allow = 0x7fff0000_u32
    Deny = 0x50001_u32
end

module ISM::Core::Linux::VolumeProbe

    # A private socket carries only read-only descriptors prepared by ISM.
    def self.transfer(socket, descriptor : Int32?)
        token = 1_u8
        part = LibC::Iovec.new
        part.iov_base = pointerof(token).as(Void*)
        part.iov_len = 1
        size = sizeof(LibC::Cmsghdr)
        storage = StaticArray(UInt64, 3).new(0_u64)
        header = storage.to_unsafe.as(LibC::Cmsghdr*)
        handle = (storage.to_unsafe.as(UInt8*) + size).as(Int32*)
        packet = LibC::Msghdr.new
        packet.msg_iov = pointerof(part)
        packet.msg_iovlen = 1
        packet.msg_control = header.as(Void*)
        packet.msg_controllen = sizeof(typeof(storage))

        if descriptor
            header.value.cmsg_len = size + sizeof(Int32)
            header.value.cmsg_level = LibC::SOL_SOCKET
            header.value.cmsg_type = 1
            handle.value = descriptor

            unless LibC.sendmsg(socket, pointerof(packet), 0) == 1
                raise IO::Error.new(Default::Ready)
            end
        elsif LibC.recvmsg(socket, pointerof(packet), 0x40000000) != 1 || token != 1 || (packet.msg_flags & 8) != 0 ||
              header.value.cmsg_len != size + sizeof(Int32) || header.value.cmsg_level != LibC::SOL_SOCKET ||
              header.value.cmsg_type != 1 || handle.value < 3
            raise IO::Error.new(Default::Ready)
        end

        handle.value
    rescue failure
        raise failure
    end
end
