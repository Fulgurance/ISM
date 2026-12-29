require "json"
require "digest/sha512"

module ISM::Core::Linux::Fuse

    module Default
        Device = "/dev/fuse"
        Worker = "/usr/lib/ism/ism-fuse-worker"
        Environment = {"GC_MARKERS" => "1", "CRYSTAL_WORKERS" => "1"}
        Failure = "Authenticated FUSE failed. Compilation and publication refused"
        Unsupported = "AuthenticatedFuse requires Linux FUSE, the ISM FUSE worker and five exclusive subordinate IDs"
        Attributes = "AuthenticatedFuse cannot safely expose this metadata"
        Block = 65536
        Fanout = 64
        Limit = 128 * 1024 * 1024
        Prefix = "fuse1-"
        Root = "/"
        Ready = 0x52_u8
        FileMode = 0o100000
        LinkMode = 0o120000
        DirectoryMode = 0o040000
        Mask = 0o170000
        ReadOnly = 0o555
        Calls = %w(read write writev readv pread64 close fstat newfstatat lseek mmap munmap mprotect brk madvise futex rt_sigaction rt_sigprocmask rt_sigreturn sigaltstack clock_gettime getpid gettid getuid geteuid getgid getegid getrandom sched_yield exit exit_group restart_syscall poll ppoll)
    end

    alias Node = NamedTuple(path: String, mode: Int32, uid: UInt32, gid: UInt32, offset: Int64, size: Int64, link: String, group: String)
    alias Inventory = NamedTuple(key: String, length: Int64, salt: String, root: String, nodes: Array(Node))

    def self.hash(salt, bytes)
        Digest::SHA512.new.update(salt).update(bytes).final
    rescue failure
        raise failure
    end

    def self.root(salt, leaves)
        level = leaves

        while level.size > 64
            upper = IO::Memory.new
            offset = 0

            while offset < level.size
                part = level[offset, Math.min(level.size - offset, Default::Fanout * 64)]

                upper.write(hash(salt: salt, bytes: part))
                offset += part.size
            end

            level = upper.to_slice
        end

        hash(salt: salt, bytes: level).hexstring
    rescue failure
        raise failure
    end
end
