module ISM::Core::Parallelism::Default

    Auto = "automatic"
    Physical = "physical"
    Modes = %w(automatic physical logical)
    Reset = "default"
    MaxJobs = 99999
    GiB = 1_i64 << 30
    Invalid = "Choose automatic, physical or logical"
    UnknownMinimum = "Cannot verify the minimum memory required by the port"
    Unknown = "Cannot determine build resources. Using one job"
    Shortage = "Build requires %s bytes after reservation. Available bytes %s"
    Capped = "Requested %s jobs. Using %s under the active CPU or port limit"
    Event = "build-memory-approval "
    Question = "Estimated memory is insufficient for %s build job(s). Continue?"
    Warning = "Memory estimate exceeded. Confirmation required at execution"
    Refused = "Build stopped. Reduce build jobs or free memory before retrying"
    Plan = "Estimated jobs"

end
