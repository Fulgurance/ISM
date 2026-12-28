module ISM::Option::Tools::GenerateCompilationPolicy::Default

    ShortText = "-g"
    LongText = "generatecompilationpolicy"
    Description = "Print a candidate from measured system calls."
    Usage = "#{ISM::CommandLine::Default::Name} tools generatecompilationpolicy [software or directory] [measurements?]"
    Examples = ["#{ISM::CommandLine::Default::Name} tools generatecompilationpolicy Zlib"]

end
