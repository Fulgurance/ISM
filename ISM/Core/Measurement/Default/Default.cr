module ISM::Core::Measurement::Default

    Monitor = "/usr/lib/ism/ism-measure"
    Directory = "/var/lib/ism-measurements"
    Secret = "identity"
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
    SessionId = /\A[0-9a-f]{24}\z/
    SessionDomain = "ISM compilation session v1\n"
    Manifest = "Result.inf"
    Incomplete = "Incomplete"
    Complete = "Complete"
    FailedState = "Failed"
    Detection = "Detection"
    Test = "Test"
    Installation = "Installation"
    Missing = "No compatible completed measurement session for this installer"
    Disabled = "Compilation analysis is disabled. Review CompilationAnalysis in the host security settings."
    Options = "Expected withOption=NAME, withoutOption=NAME, withEachOption or withAllCombinations"
    NoBuild = "No compatible build configuration"
    Unsupported = "This installer needs a specialised build environment. Analysis stopped before running it."
    Each = "witheachoption"
    All = "withallcombinations"
    Enable = "withoption"
    Disable = "withoutoption"

end
