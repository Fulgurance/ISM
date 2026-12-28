module ISM::Core::Measurement::Default

    Monitor = "/usr/lib/ism/ism-measure"
    Directory = "/var/lib/ism-measurements"
    Secret = "identity"
    Domain = "ISM measurement v1\n"
    Extension = ".inf"
    Backends = %w(ebpf strace)
    Counters = 1286
    Calls = 512
    Arguments = %w(mmap mprotect socket socketpair)
    Width = 65
    Unavailable = "Compilation measurement needs ism-measure, cgroup v2 and working eBPF or strace"
    Skipped = "    Compilation measurement unavailable (Automatic)"
    Fallback = "    Using strace for compilation measurement. Builds may take longer"
    Active = "    Measuring external build commands with eBPF"
    Failed = "Incomplete compilation measurement. ISM stopped the build."
    Invalid = "Untrusted or incompatible compilation measurement"
    Kernel = "kernel"
    Name = /\A[0-9a-f]{128}\z/
    Summary = /\A[0-9a-f]{32}\.inf\z/
    Missing = "No signed measurements for this installer"
    Ambiguous = "Choose one measurement directory from the following list"

end
