module ISM::Core::Worker::Default

    NativeCompiler = "/usr/lib64/crystal/crystal"
    CompilerFlags = ["--no-color", TaskProgram::Default::LinkFlags]
    Runtime = {{ read_file("#{__DIR__}/../Runtime/Runtime.cr") }}
    Entry = <<-'CODE'

        phase = ARGV.first
        installer = Target.new

        case phase
        when "prepare"
            installer.prepare
        when "configure"
            installer.configure
        when "build"
            installer.build
        when "prepareInstallation"
            installer.prepareInstallation
        else
            raise ArgumentError.new(phase)
        end

        installer.finish
        CODE
    Automatic = ISM::Core::Security::Policy::Default::Auto
    Disabled = ISM::Core::Security::Policy::Default::Off
    SkipFilesystem = "    Filesystem isolation unavailable for this bootstrap plan (Automatic)"
    SkipProcess = "    Process isolation unavailable without exclusive subordinate IDs (Automatic)"
    SkipLimits = "    Resource restrictions unavailable without prlimit (Automatic)"
    PrivateHome = "/tmp"
    Command = %w(--unshare-user --die-with-parent --new-session --cap-drop ALL)
    Processes = %w(--unshare-pid --unshare-ipc --unshare-uts --proc /proc)
    Workspace = "/workspace/Sources"
    Stage = "/workspace/Staged"
    MissingView = "Filesystem isolation requires a verified build environment with a shell. No host fallback is permitted."
    Limiter = "/usr/bin/prlimit"
    Limits = %w(--nproc=4096:4096 --core=0:0 --)
    Maintenance = %w(/usr/bin/chattr /usr/bin/useradd /usr/bin/groupadd /usr/bin/userdel /usr/bin/groupdel /usr/bin/usermod /usr/bin/groupmod /usr/sbin/useradd /usr/sbin/groupadd /usr/sbin/userdel /usr/sbin/groupdel /usr/sbin/usermod /usr/sbin/groupmod)
    Status = "--json-status-fd"
    Incomplete = "Lost the build supervisor during %s. ISM stopped the build."
    Launcher = "/usr/bin/bwrap"
    Libraries = %w(/lib64 /lib /usr/lib64 /usr/lib)
    PhaseRuntime = %w(--tmpfs /run)
    Launch = %w(--unshare-all --new-session --die-with-parent --cap-drop ALL --clearenv --dev /dev --proc /proc --tmpfs /tmp --dir /workspace --chdir /workspace --perms 0555 --ro-bind-data)
    Aliases = {"currentArchitecture" => "architecture", "dirEntries" => "dirEach"}
    Probe = %w(--unshare-all --new-session --die-with-parent --cap-drop ALL --ro-bind / / -- /usr/bin/true)
    InventoryLaunch = Launch.reject { |argument| argument == "--chdir" || argument == "/workspace" || argument == "--dir" }
    Program = "/worker"
    MaxMessage = 1048576
    MaxDirectories = 64
    MaxPath = 4096
    Phases = %w(prepare configure build prepareInstallation)
    Finish = "finish"
    Invalid = "Invalid installation worker request"
    Failed = "The installation worker failed during %s"
    Unsafe = "Unsafe worker cache or signing key"
    Cache = "workers"
    Key = "identity"
    CompilerSlots = 2
    CompilerFirst = Elf::Default::First + Elf::Default::Jobs
    CompilerMemory = 2_i64 * Parallelism::Default::GiB
    ProgramName = "installer"
    Temporary = ".partial"
    Signature = ".sig"
    Subordinates = {"/etc/subuid", "/etc/subgid"}
    FirstSubordinate = 65536
    NoRange = "Process isolation requires at least four exclusive subordinate IDs for ism in both /etc/subuid and /etc/subgid."
    MissingLimits = "Build resource restrictions require prlimit on the host."
    Compiler = TaskWorkspace::Default::Compiler
    MissingLauncher = "Install bubblewrap on the host. ISM requires #{Launcher}."
    UnusableLauncher = "The host must provide an executable #{Launcher}. Check its permissions and mount options."
    MissingPrivilegesUtility = "Install setpriv from util-linux on the host to run installation workers."
    ProbeFailure = "Host worker isolation failed for the ism account. Check Bubblewrap and host user namespace policy. %s"
    ProbeDetailLimit = 512
    ProbeStatus = "Bubblewrap status %s"
    Kinds = {:work, :source, :build, :staged, :symbolicLink, :symbolicLinkByOverwrite, :hardLink}
end
