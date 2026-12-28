module ISM::Core::CallFilter::Default

    FileName = "CompilationPolicy.inf"
    ArgumentConflict = "Individual argument restrictions need individual compilation policies at the same or a higher level"
    Arguments = {"socket" => "domains", "socketpair" => "domains", "mprotect" => "protections", "mmap" => "protections"}
    ProtectionBits = {"PROT_NONE" => 0_u64, "PROT_READ" => 1_u64, "PROT_WRITE" => 2_u64, "PROT_EXEC" => 4_u64}
    Conflict = "Individual compilation policies need system-call filtering at the same or a higher level"
    Missing = "Missing compilation policy for %s"
    Invalid = "Invalid or outdated compilation policy for %s"
    Unavailable = "System-call filtering unavailable on this host"
    Skipped = "Individual policy unavailable, using basic filtering for %s"
    Failed = "Unable to prepare the system-call filter"
    Denied = "No authorised compilation command for %s"
    Blocked = "Possible system-call denial during %s (SIGSYS). Check the build log and the active system-call policy."
    BlockedStatus = 159
    Review = "Compilation permission changes"
    Probe = "ToolLookup"
    Internal = "Workspace"
    Lookup = %w(
        access arch_prctl brk chdir close dup dup2 execve fcntl fstat futex getcwd getegid geteuid
        getgid getpgrp getpid getppid getrandom getresgid getresuid getuid ioctl lseek mmap mprotect
        munmap newfstatat openat pread64 prlimit64 read rseq rt_sigaction rt_sigprocmask rt_sigreturn
        set_robust_list set_tid_address uname write
    )
    Helpers = %w(
        prepare configure build prepareInstallation writeFile appendToFile appendFromFile
        replaceTextInFiles deleteMatchingFiles createSymlink createFile copyFile copyDirectory moveFile
        createDirectory deleteDirectory deleteFile
    )
    Phase = "Phase"
    Command = "Command"
    Added = "New calls"
    Architecture = "x86_64"
    Version = "1"
    Parameter = "--seccomp"
    Memfd = "ism-seccomp"
    Terminate = 0x80000000_u32
    Allow = 0x7fff0000_u32
    Unsupported = 0x00050026_u32
    Equal = 4
    Mask = 7
    # Reject namespace creation and ptrace flags. clone3 cannot be inspected by seccomp.
    ForbiddenClone = 0x7e822000_u64
    Phases = %w(PREPARE CONFIGURE BUILD PREPAREINSTALLATION)
    Identifier = /\A[A-Za-z][a-zA-Z0-9_.+-]*\z/
    Header = %w(FORMATVERSION ARCHITECTURE INSTALLER PASSES)
    Worker = %w(
        wait4 stat arch_prctl brk clock_gettime clock_nanosleep close dup dup2 epoll_create1 epoll_ctl
        epoll_wait epoll_pwait eventfd2 execve exit exit_group fcntl fstat futex getcwd getdents64
        getegid geteuid getgid getpid getppid getrandom gettid getuid ioctl lseek madvise mmap mprotect
        mremap munmap newfstatat openat pipe2 poll ppoll pread64 prlimit64 read readlink readv rseq
        rt_sigaction rt_sigprocmask rt_sigreturn sched_getaffinity sched_yield set_robust_list
        set_tid_address sigaltstack statx sysinfo tgkill timerfd_create timerfd_settime uname write
        writev access clone clone3 getrlimit getrusage gettimeofday prctl restart_syscall
    )
    Workspace = (Worker + %w(
        chdir chmod copy_file_range dup3 faccessat faccessat2 fadvise64 fchdir fchmod fchmodat fchown
        fchownat flistxattr flock fsetxattr fstatfs fsync ftruncate getgroups getpeername getpgrp
        getresgid getresuid getxattr link linkat listxattr llistxattr lstat mkdir mkdirat open openat2
        pselect6 readlinkat rename renameat renameat2 rmdir sched_getscheduler splice statfs symlink
        symlinkat umask unlink unlinkat utimensat
    )).uniq
    Commands = (Worker + %w(
        alarm chdir chown chmod clock_getres close_range copy_file_range creat dup3
        execveat faccessat faccessat2 fadvise64 fallocate fchdir fchmod fchmodat fchown
        fchownat fdatasync fgetxattr flistxattr flock fork fremovexattr fsetxattr
        fstatfs fsync ftruncate getcpu getgroups getpeername getpgid getpgrp getresgid
        getresuid getsid getsockname getsockopt getxattr inotify_add_watch inotify_init1
        inotify_rm_watch kill landlock_add_rule landlock_create_ruleset landlock_restrict_self
        lchown lgetxattr link linkat listxattr llistxattr lstat memfd_create mkdir mkdirat
        mknod mknodat msync nanosleep open openat2 pipe preadv pselect6 pwrite64 pwritev
        readlinkat recvfrom recvmmsg recvmsg removexattr rename renameat renameat2 rmdir
        rt_sigsuspend rt_sigtimedwait sched_getparam sched_getscheduler select sendfile
        sendmsg sendto setitimer setpgid setrlimit setsid setsockopt setxattr shutdown
        socket socketpair splice stat statfs symlink symlinkat time times truncate umask
        unlink unlinkat utime utimensat utimes vfork wait4 waitid bind connect listen accept accept4
    )).uniq

end
