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
end
