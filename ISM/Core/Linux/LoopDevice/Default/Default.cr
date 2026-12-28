module ISM::Core::Linux::LoopDevice::Default

    Control = "/dev/loop-control"
    Prefix = "/dev/loop"
    ControlMajor = 10
    ControlMinor = 237
    LoopMajor = 7
    GetFree = 0x4c82_u64
    Configure = 0x4c0a_u64
    Status = 0x4c05_u64
    Size = 0x80081272_u64
    ReadOnly = 1_u32
    AutoClear = 4_u32
    Flags = ReadOnly | AutoClear
    OpenFlags = LibC::O_CLOEXEC | LibC::O_NOFOLLOW | LibC::O_NONBLOCK
    Attempts = 16
    RetryDelay = 5.milliseconds
    MaximumRetryDelay = 100.milliseconds
    Invalid = "Unexpected loop device or image identity at %s"
    Failed = "Linux loop device operation failed at %s"
    Busy = "No free loop device after %d attempts"
    Unsupported = "Linux loop configuration is unavailable"
    Probe = "ism-loop-probe"
    ProbeSize = 4096_i64
    CloseOnExec = 1_u32
end
