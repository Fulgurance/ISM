module ISM::Core::Linux::Memory::Default

    Membership = "/proc/self/cgroup"
    Unified = "0::/"
    Hierarchy = "/sys/fs/cgroup"
    Info = "/proc/meminfo"
    Total = /^MemTotal:\s+(\d+) kB/m
    Available = /^MemAvailable:\s+(\d+) kB/m
    Limit = "memory.max"
    Current = "memory.current"
    Unlimited = "max"
    Invalid = "Cannot determine the current cgroup"

end
