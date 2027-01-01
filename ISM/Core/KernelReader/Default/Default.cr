module ISM::Core::KernelReader::Default

    Limit = 4 * 1024 * 1024
    ImageLimit = 128 * 1024 * 1024
    PayloadLimit = 256 * 1024 * 1024
    Lz4Block = 8 * 1024 * 1024
    LzoBlock = 256 * 1024
    LzoMagic = "\x89LZO\x00\x0d\x0a\x1a\x0a"
    Block = 131072
    Header = 600
    Start = "IKCFG_ST\x1f\x8b\x08"
    Finish = "IKCFG_ED"
    Memory = 536870912_u64
    Seconds = 10_u32
    Calls = %w(read write close exit exit_group brk mmap munmap mprotect madvise futex clock_gettime rt_sigreturn rt_sigprocmask getpid gettid sched_yield fstat lseek writev)
    Missing = 3
    Unsupported = 4
    Running = "/proc/config.gz"
    Failed = "Kernel configuration extraction failed. Check the image, task isolation and decoder limits."
    Unknown = "Unsupported kernel image format. Supply the authenticated configuration or rebuild the kernel."
    Invalid = "Invalid kernel configuration stream"
    Embedding = "embedConfig"
end
