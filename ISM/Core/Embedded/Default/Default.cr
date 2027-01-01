module ISM::Core::Embedded::Default

    Transfer = "transfer"
    Inventory = "inventory"
    Elf = "elf"
    Fuse = "fuse"
    Installation = "installation"
    Downloader = "downloader"
    Names = [Downloader, Transfer, Inventory, Elf, Fuse, Installation]
    Executable = "/proc/self/exe"
    Descriptors = "/proc/self/fd"
    MemoryPolicy = "/proc/sys/vm/memfd_noexec"
    Event = "worker"
    Temporary = "/var/tmp"
    Invalid = "Embedded worker verification failed. Rebuild with crystal run CompileISM.cr"
    AccessMask = 3
    BlockSize = 65536
    InvalidSource = "Expected a read-only ISM executable descriptor"
    ReadFailure = "Cannot read the embedded worker from the running ISM executable"
    Seals = 15
    AddSeals = 1033
    GetSeals = 1034
    ExecutableMemory = 0x13_u32
    LegacyMemory = 3_u32
end
