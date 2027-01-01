module ISM::Core::TaskProgram::Default

    Transfer = "transfer"
    Inventory = "inventory"
    Elf = "elf"
    Fuse = "fuse"
    Installation = "installation"
    KernelReader = "kernel-reader"
    Extraction = "extraction"
    Downloader = "downloader"
    Validator = "validator"
    VolumeProbe = "volume-probe"
    Installer = "installer"
    Sources = {
        VolumeProbe => "Linux/VolumeProbe/Runtime/Runtime.cr",
        Validator => "Hardening/Runtime/Runtime.cr",
        KernelReader => "KernelReader/Runtime/Runtime.cr",
        Extraction => "Extraction/Extraction.cr",
        Downloader => "Downloader/Downloader.cr",
        Transfer => "FileWorker/Runtime/Runtime.cr",
        Inventory => "Worker/Inventory/Inventory.cr",
        Elf => "Elf/Runtime/Runtime.cr",
        Fuse => "Linux/Fuse/Runtime/Runtime.cr",
        Installation => "InstallationRuntime/InstallationRuntime.cr",
    }
    Linker = "ld.bfd"
    ReferenceFlag = "-fuse-ld=bfd"
    Toolchain = ["/usr/bin/cc", File.join("/usr/bin", Linker)]
    LinkFlags = "--link-flags=#{ReferenceFlag} #{Hardening::Default::Protections}"
    Flags = ["--release", LinkFlags]
    Options = {Transfer => ["--prelude=empty"], Inventory => ["-Dpreview_mt", "-Dexecution_context"]}
    Root = "/usr/lib/ism"
    Directory = "/var/lib/ism-tasks/internal"
    Identity = "identity"
    Domain = "ISM-internal-task-1"
    Header = 128
    Missing = "Internal task compilation needs 13 exclusive subordinate IDs for ism in /etc/subuid and /etc/subgid"
    Invalid = "Internal task authentication failed. Inspect the protected task cache and matching ISM sources"
    Mismatch = "Install the matching root-owned ISM sources under /usr/lib/ism"
    CompilerFailed = "Cannot compile the internal %s task"
    ValidationFailed = "Restricted executable validation failed. Check isolation, the validator and the documented linker protections."
    Fingerprint = {{ run("../Fingerprint.cr") }}
    Descriptors = "/proc/self/fd"
    MemoryPolicy = "/proc/sys/vm/memfd_noexec"
    Event = "worker"
    Temporary = "/var/tmp"
    Seals = 15
    AddSeals = 1033
    GetSeals = 1034
    ExecutableMemory = 0x13_u32
    LegacyMemory = 3_u32
end
