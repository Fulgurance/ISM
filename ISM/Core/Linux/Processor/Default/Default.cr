module ISM::Core::Linux::Processor::Default

    Status = "/proc/self/status"
    Allowed = /^Cpus_allowed_list:\s+([0-9,\-]+)$/m
    Siblings = "/sys/devices/system/cpu/cpu%d/topology/thread_siblings_list"
    Quota = "cpu.max"
    Invalid = "Cannot determine available CPUs"

end
