module ISM::Core::Hardening::Default

    SelfPath = "/proc/self/exe"
    Failure = "Executable hardening failed. Rebuild with the documented PIE, full RELRO and non-executable stack flags."
    Protections = "-Wl,-z,relro,-z,now,-z,noexecstack -pie"
    Prefix = "\x7fELF\x02\x01\x01"
    Interpreters = {"/lib64/ld-linux-x86-64.so.2\0", "/lib/ld-musl-x86_64.so.1\0"}
    Header = 64
    Entry = 56
    MaxHeaders = 128
    MaxDynamic = 65536
    MaxSize = 512_i64 * 1024 * 1024
    Page = 4096_i64
    Stack = 0x6474e551
    Relro = 0x6474e552
    Flags1 = 0x6ffffffb
    Pie = 0x08000000
    Memory = 512_u64 * 1024 * 1024
    Seconds = 10_u32
    Calls = %w(read pread64 close exit exit_group brk mmap munmap mprotect madvise futex clock_gettime rt_sigreturn rt_sigprocmask getpid gettid sched_yield fstat newfstatat lseek)
end
