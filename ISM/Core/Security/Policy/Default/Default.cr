module ISM::Core::Security::Policy::Default

    Host = "host"
    Target = "target"
    Required = "Required"
    Auto = "Automatic"
    Off = "Disabled"
    States = [Required, Auto, Off]
    Names = %w(SourceAuthentication InstallationSigning IntegrityChecks DependencyIntegrity VulnerabilityChecks CatalogueFreshness FilesystemIsolation ProcessIsolation NetworkIsolation ResourceRestrictions SystemCallFiltering IndividualCompilationPolicies IndividualArgumentRestrictions CompilationMeasurement CompilationAnalysis DependencyPreverification KernelDependencyVerification WorkspaceIntegrity ElfInspection SourceIntegrity StorageRecovery ConfidentialMemory)
    Labels = ["Source authentication", "Installation signing", "Integrity checks", "Dependency integrity", "Vulnerability checks", "Catalogue freshness", "Filesystem isolation", "Process isolation", "Network isolation", "Resource restrictions", "System-call filtering", "Compilation policies", "Argument restrictions", "Compilation measurement", "Compilation analysis", "Dependency preverification", "Kernel verification", "Workspace integrity", "ELF inspection", "Source integrity", "Storage recovery", "Confidential memory"]
    Fields = %w(dependencyIntegrity fallbackRules vulnerabilityChecks catalogueFreshness filesystemIsolation processIsolation networkIsolation resourceRestrictions systemCallFiltering individualCompilationPolicies individualArgumentRestrictions compilationMeasurement compilationAnalysis dependencyPreverification kernelDependencyVerification workspaceIntegrity storageRecovery securityProfile)
    Confidential = "ConfidentialMemory"
    Protected = "ProtectedMemory"
    Sodium = "Libsodium"
    Recovery = "StorageRecovery"
    Descriptions = [
        "Verifies signed mirror catalogues and checks each source against its authenticated SHA-512 digest before extraction.",
        "Signs the installed inventory and the recorded build protections.",
        "Authenticates installation records and checks selected build inputs. Full file verification is a separate operation.",
        "Verifies the selected build inputs. DmVerity requires LoopDevice. FsVerityImage can use FileBacked or LoopDevice. Both check blocks during reads. FsVerityFiles verifies individual file contents without an image. Metadata and paths lack continuous authentication. A private verified copy lacks this continuous check.",
        "Checks plans against port advisories. Required needs a trusted catalogue pin for each assessed package. Automatic uses available advisories.",
        "Rejects expired signed catalogues. Automatic also requires a current catalogue after refresh. Check your clock when renewal fails.",
        "Build commands see verified dependencies and writable work areas. When dependency integrity is disabled ISM creates private verified copies, requiring extra space and preparation time.",
        "Runs build commands in private process, IPC and hostname namespaces. Recipe workers need four subordinate user and group IDs assigned to ism. Required also needs writable cgroup v2 with cgroup.kill for supervised tasks. Automatic permits child supervision alone only with Reduced fallback.",
        "Places build commands in a private network namespace without external connectivity.",
        "Limits the number of processes per build account and prevents core dumps during compilation.",
        "Limits Linux system calls and sensitive arguments for recipe workers and external build commands using libseccomp and Bubblewrap.",
        "Restricts external commands by phase, command, installation pass and options. Requires system-call filtering. Automatic reports missing coverage. Required refuses it.",
        "Narrows permitted socket domains and memory protections for an individual command. Requires individual compilation policies. ISM always enforces internal limits.",
        "Counts external build calls and selected arguments in a private cgroup. By default ISM tries eBPF first, then strace. Measurement needs a working collector. Measurements never grant permissions.",
        "Permits explicit isolated policy detection and testing on this host. Both require verified inputs, isolation, filtering and live measurement. No analysis starts automatically.",
        "Required and Automatic read the full protected image or file selection before use. This setting is inactive for private copies and when dependency integrity is disabled.",
        "Required excludes userspace verification and private copies. Automatic prefers kernel verification by default. Disabled removes this requirement. Inactive when dependency integrity is disabled.",
        "Checks signed inventories between compilation phases. BtrfsSnapshot shares initial storage. Reflink clones files individually. PrivateCopy requires space for the full tree. Every method verifies the working copy.",
        "Checks binary dependencies, versions and hardening in an isolated process for each file. Libelf reads binary metadata. Readelf needs the isolated tools directory and extra parsing. Up to four workers use sealed snapshots within the available memory budget.",
        "Verifies each archive against the signed SHA-512 digest. FsVerity also checks stored blocks on read. VerifiedFile requires Reduced fallback, uses less disk and saves sealing time. Both stream through bounded buffers.",
        "Protects storage snapshots and the operation journal. Required needs a provisioned TPM. Automatic permits host anchoring only with explicit Reduced fallback.",
        "Protects credentials and signing seeds. Only an explicit Reduced override for ConfidentialMemory permits unlocked pages. Swapping can expose secrets."
    ]
    Effects = ["Filesystem isolation uses private verified copies instead. Allow extra disk space and preparation time.", "Automatic advisory checks are skipped. Manual audits remain available.", "Expired catalogues may be accepted. Signature and rollback checks remain mandatory.", "Build tools use the normal host or target filesystem.", "Build commands share the surrounding process namespace.", "Build commands may use the surrounding network.", "Build commands inherit the existing process limits.", "Workers lose the ISM system-call filter.", "External commands use only the general filtering setting.", "Only mandatory argument limits apply.", "The host collects no automatic build measurements. Active command filters still apply.", "Dedicated detection and testing are unavailable. Existing signed sessions can still generate policies.", "Signature checks, protected identity and verification during reads remain enforced. Unused damaged blocks may go undetected.", "Allows authorised userspace verification. The dependency integrity policy still applies.", "Skips intermediate inventories. Private workspaces and checkpoint verification remain mandatory.", "", "", "An interrupted destructive operation may require manual investigation after reboot. Each plan needs separate confirmation.", "Locked memory remains mandatory unless Reduced is explicitly authorised."]
    Directory = "/etc/ism/security/profiles"
    Extension = ".inf"
    Name = /\A[A-Za-z][A-Za-z0-9_-]{0,47}\z/
    Invalid = "Invalid security policy or profile"
    Missing = "Security profile not found"
    Unknown = "Unknown protection. Run ism security show to list protections."
    Scope = "Choose host or target"
    State = "Choose Required, Automatic or Disabled"
    Foundation = "This protection is mandatory"
    Equivalent = "Equivalent"
    ReducedMode = "Reduced"
    Inherit = "Inherit"
    Preferences = "FallbackRules"
    Reset = "reset"
    ResetFallback = "resetfallback"
    SetFallback = "setfallback"
    SetState = "setstate"
    SetImplementation = "setimplementation"
    AddAlternative = "addalternative"
    RemoveAlternative = "removealternative"
    Applied = "Implementation evidence"
    Preverification = "DependencyPreverification"
    Integrity = "DependencyIntegrity"
    Measurement = "CompilationMeasurement"
    Verity = "DmVerity"
    Attachment = "Attachments"
    PreferredAttachment = "Preferred attachment"
    KernelTitle = "Dependency image requirements"
    MissingDefinition = "Missing kernel requirements for %s. Synchronise the implementation port."
    Direct = "FileBacked"
    Loop = "LoopDevice"
    Attachments = [Direct, Loop]
    SetAttachment = "setattachment"
    AddAttachment = "addattachment"
    RemoveAttachment = "removeattachment"
    AttachmentActions = [SetAttachment, AddAttachment, RemoveAttachment]
    InvalidAttachment = "Choose FileBacked or LoopDevice for DependencyIntegrity. Keep at least one attachment."
    NoAttachment = "No permitted image attachment is available"
    ImageMount = "ErofsMount"
    SquashMount = "SquashfsMount"
    Erofs = "EROFS"
    Squash = "SquashFS"
    Builders = {Erofs => "ErofsImageCreation", Squash => "SquashfsImageCreation(Zstd)"}
    Formats = [Erofs, Squash]
    Format = "Image formats"
    PreferredFormat = "Preferred format"
    SetFormat = "setformat"
    AddFormat = "addformat"
    RemoveFormat = "removeformat"
    FormatActions = [SetFormat, AddFormat, RemoveFormat]
    InvalidFormat = "Choose EROFS or SquashFS for DependencyIntegrity. Keep at least one format."
    FormatConflict = "SquashFS needs LoopDevice. Allow EROFS or permit loop devices."
    FormatInfo = "Both formats verify blocks on read with verity. Compression takes time and saves disk space. Separate formats use separate cache entries. Peak RAM depends on the build. SquashFS needs a loop device and cannot preserve POSIX ACLs."
    FormatExcluded = "Excluded by attachment or fallback rules"
    FormatCheck = "Metadata checked during build preparation"
    MissingFormat = "No compatible image format"
    AclReason = "SquashFS cannot preserve required POSIX access rules"
    FormatChoice = "Image format"
    FormatTools = "Image formats in preference order"
    NoKernel = "Kernel support unavailable for %s"
    KernelField = "KERNELDEPENDENCIES"
    Fuse = "AuthenticatedFuse"
    KernelCheck = "KernelDependencyVerification"
    FuseNote = "AuthenticatedFuse — userspace verification. Requires strict filesystem isolation, Automatic dependency integrity and Reduced fallback. Fresh phase workers repeat reads. Uncompressed containers use extra disk and memory for hashes. No loop or OverlayFS required."
    KernelOnly = "Kernel verification required"
    FsFiles = "FsVerityFiles"
    ReducedFiles = "FsVerityFiles — continuous file contents verification only. Metadata and paths are checked at preparation. Each selection needs a separate tree and time to seal each file. File cache memory varies with the workload."
    FileRestriction = "FsVerityFiles requires Automatic dependency integrity, filesystem isolation and Reduced fallback"
    FsImage = "FsVerityImage"
    DmUnavailable = "Linux cannot provide the dm-verity target"
    FsUnavailable = "The cache filesystem lacks the requested fs-verity support"
    Copy = "VerifiedCopy"
    Bpf = "Ebpf"
    Trace = "Strace"
    CacheReader = "Loader cache reader"
    NativeCache = "Native glibc cache inspection"
    InspectorSlots = "Inspection workers"
    InspectorLimit = "One per file, up to four at once"
    ElfInspection = "ElfInspection"
    NativeElf = "Libelf"
    ExternalElf = "Readelf"
    RecoveryProvider = "StorageRecovery"
    ProcessProvider = "ProcessContainment"
    WorkspaceProvider = "WorkspaceInventory"
    Workspace = "WorkspaceIntegrity"
    Snapshot = "BtrfsSnapshot"
    Clone = "Reflink"
    PrivateTree = "PrivateCopy"
    Source = "SourceIntegrity"
    SealedSource = "FsVerity"
    PlainSource = "VerifiedFile"
    Methods = {Confidential => [Sodium, Protected], Source => [SealedSource, PlainSource], Workspace => [Snapshot, Clone, PrivateTree], ElfInspection => [NativeElf, ExternalElf], Integrity => [Verity, FsImage, Fuse, FsFiles, Copy], Measurement => [Bpf, Trace]}
    Requirements = {
        Sodium => %w(ConfidentialAllocator),
        NativeElf => %w(ElfLibrary),
        ExternalElf => %w(ElfInspection),
        Fuse => %w(FuseLibrary),
        Verity => %w(VerityDeviceManagement DeviceMapperManagement),
        Bpf => %w(BpfMeasurement),
        Trace => %w(SystemCallTracing),
    }
    MethodsTitle = "Implementations"
    Preferred = "Preferred implementation"
    Alternatives = "Standby alternatives"
    Fallback = "Fallback"
    Inherited = " (inherited)"
    Unverified = "Unverified until target execution"
    Probe = "Check during build preparation"
    TraceEvent = "/sys/kernel/tracing/events/raw_syscalls/sys_enter/id"
    MapperControl = "/dev/mapper/control"
    Reason = "Selection reason"
    MissingTool = "Missing %s"
    ReducedCopy = "VerifiedCopy — no continuous verification. Copying and rechecking take time and require an uncompressed private tree. File cache memory varies with the workload."
    InvalidFallback = "Choose Equivalent, Reduced or Disabled. Use Inherit on a protection."
    InvalidMethod = "Unknown or unsupported implementation for this protection"
    InvalidAlternative = "Select a different standby implementation"
    CopyRestriction = "VerifiedCopy requires Automatic dependency integrity, filesystem isolation and Reduced fallback"
    ReductionDenied = "%s cannot be disabled under the selected fallback policy. %s"
    NoMethod = "No authorised implementation for %s. %s"
    SecurityTools = "Target security requirements"
    SelectedMethod = "Selected implementation"
    FallbackWarning = "    Reduced protection for %s — %s"
    RequireFallback = "    Use an authorised alternative or change the security policy before retrying."
    TraceTool = "/usr/bin/strace"
    ImplementationPrefix = "Implementation:"
    UnavailableReason = "Missing platform support"
    ConfigurationKey = "Configuration"
    UsePolicy = "Use ism security host vulnerabilitychecks setState disabled to disable automatic vulnerability checks."
    Cancelled = "    Pending changes cleared"
    Same = "    No changes needed"
    HostQuestion = "Apply this change to the host now?"
    Replace = "Replace this saved profile?"
    Delete = "Delete this saved profile?"
    Updated = "    Host security updated"
    Saved = "    Snapshot saved"
    Removed = "    Snapshot deleted"
    Identifier = "Identifier"
    DefaultLabel = "Default"
    HostLabel = "Host"
    TargetLabel = "Target"
    Requested = "Requested"
    WhenDisabled = "When disabled"
    Profile = "Profile"
    Activation = "At activation"
    Preflight = "At preflight"
    ByCatalogue = "Per catalogue"
    NoProfile = "None"
    Generation = "Generation"
    Record = "Installation record"
    Verified = "Verified"
    Reduced = "    %s may be skipped when unavailable"
    Width = 25
    Separator = "|"
    PendingTitle = "Pending security changes"
    HostChecks = "Host advisory checks"
    HostIntegrity = "Host dependency integrity"
    HostTitle = "Host security"
    TargetTitle = "Target security"
    Profiles = "Security profiles"
    InvalidHistory = "Unexpected installation security history format"
    History = "Installation security"
    Table = "    Protection               Policy          Effective"
    ChangeTitles = {"Setting", "Current", "Requested"}
    ProtectionTitle = "Protection"
    Changes = "    Protection               Current         Requested"
    None = "    No saved profiles"
    NoAdvisories = "    Advisory catalogues unavailable for %d packages (Automatic)"
    Unavailable = "Unavailable"
    Enabled = "Enabled"
    Skipped = "Not applicable"
    Unrecorded = "Not recorded"
    Custom = " (customised)"
    Inspection = "    Run ism security show dependencyintegrity to see policy details."
    Audit = "    Run ism security audit to check installed software."
    Verify = "    Run ism security verify to check all installed files."
    Manual = "    Run ism security host to see all protections."
    Future = "    The host policy governs this installation."
end
