module ISM::Core::Linux::VolumeProbe::Default

    Failure = "Cannot verify storage metadata for %s. Check the device, Libblkid 2.41 or newer and isolated task support."
    Missing = "Storage inspection requires 14 exclusive subordinate IDs for ism in /etc/subuid and /etc/subgid"
    Range = 14
    Capacity = 0x80081272_u64
    Superblocks = 0x86a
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
