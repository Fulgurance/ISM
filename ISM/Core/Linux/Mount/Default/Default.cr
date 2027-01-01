module ISM::Core::Linux::Mount::Default

    Probe = "/proc/self/exe"
    # Linux mount API syscall numbers on x86-64 and arm64.
    Open = 430_i64
    Configure = 431_i64
    Mount = 432_i64
    Move = 429_i64
    CloseOnExec = 1
    SetFlag = 0
    SetFd = 5
    Create = 6
    EmptyPath = 4
    CurrentDirectory = -100
    PrivateTree = 0x44000_u64
    Bind = 4096_u64
    Remount = 32_u64
    Restricted = 7_u64
    Magic = 0xe0f5e1e2_u64
    SquashMagic = 0x73717368_u64
    SquashFormat = "squashfs"
    Format = "erofs"
    Source = "source"
    ReadOnly = "ro"
    Root = "/"
    Unsupported = "File-backed EROFS requires kernel support for an open image descriptor"
    Failure = "Cannot prepare or release dependency mount at %s"
    Tree = 428_i64
    Attributes = 442_i64
    SetString = 1
    EmptyBoth = 0x44
    CloneTree = 1 | LibC::O_CLOEXEC
    Private = 0x40000_u64
    Recursive = 0x8000
    Namespace = "/proc/thread-self/ns/mnt"
    MountInfo = "/proc/thread-self/mountinfo"
    NamespaceFlag = 0x20000
    UnshareFiles = 0x200
    Empty = 0x1000
    Unique = 0x4000_u32
    NoFollow = 8
    Descriptors = "/proc/self/fd"
    Flags = {"nosuid" => 2_u32, "nodev" => 4_u32, "noexec" => 8_u32, "nosymfollow" => 0x200000_u32}
    Options = {"vfat" => "umask=0077", "btrfs" => "subvolid=5", "devpts" => "gid=5,mode=0620"}
    Directory = ISM::Core::Linux::Default::DirectoryFlags
    Methods = %w(tmpfs devpts sysfs proc ext4 btrfs vfat)
    DeviceRoot = "/dev"
    Unsafe = "Cannot verify the mount at %s. Check the filesystem and mount identity before retrying."
    Missing = "Automatic storage management requires modern mount operations and unique Linux mount IDs at %s"
    BusyRetries = 3
    Pause = 50.milliseconds
    Event = "mount"
    Isolation = "private installation namespace"
    Storage = "verified filesystem"
    Rejected = "rollback refused"
end
