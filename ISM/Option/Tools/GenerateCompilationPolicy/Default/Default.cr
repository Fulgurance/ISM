module ISM::Option::Tools::GenerateCompilationPolicy::Default

    ShortText = "-g"
    LongText = "generatecompilationpolicy"
    Description = "Print a candidate from measured system calls."
    Measurements = "measurements"
    Usage = "#{ISM::CommandLine::Default::Name} tools generatecompilationpolicy [software or directory] [measurements?]"
    Examples = ["#{ISM::CommandLine::Default::Name} tools generatecompilationpolicy ./Zlib/1.3.1 ./measurements"]

end
