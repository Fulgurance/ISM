module ISM::Core::Operation::Default

    Mounts = "/proc/self/mountinfo"
    Unified = " - cgroup2 "
    Prefix = "ism-"
    Members = "cgroup.procs"
    Kill = "cgroup.kill"
    Events = "cgroup.events"
    Empty = "populated 0"
    Missing = "ProcessIsolation requires a writable, trusted cgroup v2 hierarchy with cgroup.kill"
    Reduced = "ProcessIsolation reduced to child supervision without cgroup containment"
    Protected = "ProcessIsolation using cgroup v2"
    Baseline = "Process supervision using child adoption and process descriptors"
    StorageFailure = "Storage failed during cancellation"
    Pending = "Cancellation requested. Waiting for the current storage step to finish."
    Waiting = "Storage is still busy. ISM will keep the locks until cleanup finishes."
    Cancelled = "Cancelled before the next storage step"
    Reminder = 30.seconds
    SetupFailure = 126
    ExecFailure = 127

end
