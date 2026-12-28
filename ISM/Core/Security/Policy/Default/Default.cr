module ISM::Core::Security::Policy::Default

    Host = "host"
    Target = "target"
    Required = "Required"
    Auto = "Automatic"
    Off = "Disabled"
    States = [Required, Auto, Off]
    Names = %w(SourceAuthentication InstallationSigning IntegrityChecks DependencyImages DmVerity VulnerabilityChecks CatalogueFreshness IndividualSourceSignatures FilesystemIsolation ProcessIsolation NetworkIsolation ResourceRestrictions SystemCallFiltering IndividualCompilationPolicies IndividualArgumentRestrictions CompilationMeasurement CompilationAnalysis)
    Labels = ["Source authentication", "Installation signing", "Integrity checks", "Dependency images", "dm-verity", "Vulnerability checks", "Catalogue freshness", "Individual signatures", "Filesystem isolation", "Process isolation", "Network isolation", "Resource restrictions", "System-call filtering", "Compilation policies", "Argument restrictions", "Compilation measurement", "Compilation analysis"]
    Fields = %w(dependencyImages dmVerity vulnerabilityChecks catalogueFreshness individualSourceSignatures filesystemIsolation processIsolation networkIsolation resourceRestrictions systemCallFiltering individualCompilationPolicies individualArgumentRestrictions compilationMeasurement compilationAnalysis securityProfile)
    Descriptions = [
        "Verifies signed mirror catalogues and checks each source against its authenticated SHA-512 digest before extraction.",
        "Signs the installed inventory and the recorded build protections.",
        "Authenticates installation records and checks selected build inputs. Full file verification is a separate operation.",
        "Prepares read-only images of verified build dependencies. Requires dm-verity, EROFS and additional disk space.",
        "Checks image blocks against a verified hash tree when they are read. This protection accompanies dependency images.",
        "Checks plans against port advisories. Required needs a trusted catalogue pin for each assessed package. Automatic uses available advisories.",
        "Rejects expired signed catalogues. Automatic also requires a current catalogue after refresh. Check your clock when renewal fails.",
        "Verifies a separate Ed25519 signature on each source checksum. Automatic reports missing pairs. Invalid signatures always stop installation.",
        "Build commands see verified dependencies and writable work areas. Without dependency images ISM creates private verified copies, requiring extra space and preparation time.",
        "Runs build commands in private process, IPC and hostname namespaces. Recipe workers need four subordinate user and group IDs assigned to ism. Remaining processes are terminated when the command exits.",
        "Places build commands in a private network namespace without external connectivity.",
        "Limits the number of processes per build account and prevents core dumps during compilation.",
        "Limits Linux system calls and sensitive arguments for recipe workers and external build commands using libseccomp and Bubblewrap.",
        "Restricts external commands by phase, command, installation pass and options. Requires system-call filtering. Automatic reports missing coverage. Required refuses it.",
        "Narrows permitted socket domains and memory protections for an individual command. Requires individual compilation policies. ISM always enforces internal limits.",
        "Counts external build calls and selected arguments in a private cgroup. ISM tries eBPF first, then strace. Required stops if neither passes preflight. Measurements never grant permissions.",
        "Permits explicit isolated policy detection and testing on this host. Both require verified inputs, isolation, filtering and live measurement. No analysis starts automatically.",
    ]
    Effects = ["Filesystem isolation uses private verified copies instead. Allow extra disk space and preparation time.", "Verified dependency images cannot be prepared.", "Automatic advisory checks are skipped. Manual audits remain available.", "Expired catalogues may be accepted. Signature and rollback checks remain mandatory.", "Only catalogue signatures and authenticated source digests are checked.", "Build tools use the normal host or target filesystem.", "Build commands share the surrounding process namespace.", "Build commands may use the surrounding network.", "Build commands inherit the existing process limits.", "Workers lose the ISM system-call filter.", "External commands use only the general filtering setting.", "Only mandatory argument limits apply.", "The host collects no automatic build measurements. Active command filters still apply.", "Dedicated detection and testing are unavailable. Existing signed sessions can still generate policies."]
    Directory = "/etc/ism/security/profiles"
    Extension = ".inf"
    Name = /\A[A-Za-z][A-Za-z0-9_-]{0,47}\z/
    Invalid = "Invalid security policy or profile"
    Missing = "Security profile not found"
    Unknown = "Unknown protection. Run ism security show to list protections."
    Scope = "Choose host or target"
    State = "Choose Required, Automatic or Disabled"
    Foundation = "This protection is mandatory"
    Conflict = "Dependency images require dm-verity. Change DependencyImages to adjust both."
    UsePolicy = "Use ism security set to disable automatic vulnerability checks."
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
    HostImages = "Host dependency images"
    HostTitle = "Host security"
    TargetTitle = "Target security"
    Profiles = "Security profiles"
    History = "Installation security"
    Table = "    Protection               Policy          Effective"
    Changes = "    Protection               Current         Requested"
    None = "    No saved profiles"
    NoAdvisories = "    Advisory catalogues unavailable for %d packages (Automatic)"
    Unavailable = "Unavailable"
    Enabled = "Enabled"
    Skipped = "Not applicable"
    Unrecorded = "Not recorded"
    Custom = " (customised)"
    Inspection = "    Run ism security show dependencyimages to see policy details."
    Audit = "    Run ism security audit to check installed software."
    Verify = "    Run ism security verify to check all installed files."
    Manual = "    Run ism security show host to see all protections."
    Future = "    The host policy governs this installation."
end
