module ISM::Core::Elf::Default

    Worker = "/usr/lib/ism/ism-elf-worker"
    Tools = "/usr/lib/ism/elf-tools"
    Empty = "/run/ism-elf"
    Input = "/snapshot/input"
    Native = "Libelf"
    External = "Readelf"
    Cache = "LoaderCache"
    Loader = "Ldconfig"
    Decode = "Decode"
    Inspection = "ElfInspection"
    Invalid = "Incomplete or invalid ELF inspection"
    Missing = "Install the matching ELF worker and allocate at least six exclusive ism subordinate user and group IDs"
    NoSlot = "No exclusive ELF worker identity available"
    Limit = 16 * 1024 * 1024
    Maximum = 1024 * 1024 * 1024
    Jobs = 4
    First = 5
    Library = "libelf.so.1"
    Magic = Bytes[127, 69, 76, 70]
    Environment = {"GC_MARKERS" => "1", "CRYSTAL_WORKERS" => "1", "LC_ALL" => "C", "LD_BIND_NOW" => "1"}
    Calls = %w(read write writev readv pread64 close fstat statx newfstatat lseek fcntl mmap munmap mprotect brk madvise futex rt_sigaction rt_sigprocmask rt_sigreturn sigaltstack clock_gettime getpid gettid getuid geteuid getgid getegid getrandom sched_yield exit exit_group restart_syscall poll ppoll nanosleep clock_nanosleep mremap)
    ToolCalls = %w(openat access readlink arch_prctl set_tid_address set_robust_list rseq prlimit64 getcwd uname getdents64 readlinkat fadvise64)
    Current = "glibc-ld.so.cache1.1"
    Legacy = "ld.so-1.7.0"
    Unsupported = "Unsupported loader cache"
    Memfd = "ism-inspection"
    Seals = 15
end
