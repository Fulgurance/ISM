module ISM::Software::BuildRequirements::Default

    Section = "BUILDREQUIREMENTS"
    Memory = "memoryPerJob"
    Minimum = "minimumMemory"
    Maximum = "maximumJobs"
    Mode = "parallelism"
    Option = "option"
    Passes = "passes"
    Phases = "phases"
    Limits = [Memory, Minimum, Maximum, Mode]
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
