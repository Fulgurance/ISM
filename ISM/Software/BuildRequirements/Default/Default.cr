module ISM::Software::BuildRequirements::Default

    Section = "BUILDREQUIREMENTS"
    Memory = "memoryPerJob"
    Minimum = "minimumMemory"
    Maximum = "maximumJobs"
    Mode = "parallelism"
    Option = "option"
    Passes = "passes"
    Phases = "phases"
    Linkers = "allowedLinkers"
    Limits = [Memory, Minimum, Maximum, Mode, Linkers]
    Component = "Linker"
    Key = "Component:Linker"
    Providers = "COMPONENTS"
    Driver = "linker"
    Reference = "Bfd"
    Drivers = {Reference => ISM::Core::TaskProgram::Default::Linker, "Lld" => "ld.lld", "Mold" => "ld.mold", "Wild" => "ld.wild"}
    Bin = "/usr/bin"
    Directory = "/usr/lib/ism/linkers/%s/"
    Search = "-B" + Directory
    Alias = "ld"
    InvalidDirectory = "Unexpected contents in linker directory %s"
    IncorrectProvider = "Installed linker does not match the planned provider %s"
    ReferenceFlag = ISM::Core::TaskProgram::Default::ReferenceFlag
    Program = "LD"
    Flags = "LDFLAGS"
    Conflict = "No compatible linker for %s during %s"
    InvalidProvider = "Missing or ambiguous Linker provider for %s"
    Missing = "Missing installation record for linker %s"
    Override = /(?:^|\s)(?:-fuse-ld=|--ld-path=|-B\/usr\/lib\/ism\/linkers\/)/
    OverrideError = "A linker override conflicts with the resolved build plan"
    Warning = "Selected linker %s may have affected this failure. Recommended linker %s"
    WarningEvent = "linker-warning:"
    PlanLabel = "Linker"

    Modes = %w(Automatic Physical Logical)
    Separator = ", "
    Token = /\A[^,\s]+\z/
    GiB = "GiB"
    Size = /\A([1-9][0-9]{0,8})(MiB|GiB)\z/
    Field = /\A    ([a-zA-Z]+): (\S.*)\z/
    Invalid = "Invalid BUILDREQUIREMENTS for %s"
    InvalidList = "Separate list entries with a comma and a space in %s"
    InvalidSize = "Use positive whole MiB or GiB, for example 1536MiB"

end
