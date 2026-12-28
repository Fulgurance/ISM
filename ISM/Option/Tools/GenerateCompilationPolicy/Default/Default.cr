module ISM::Option::Tools::GenerateCompilationPolicy::Default

    ShortText = "-g"
    LongText = "generatecompilationpolicy"
    Description = "Create CompilationPolicy.inf here from a completed signed session."
    Usage = "#{ISM::CommandLine::Default::Name} tools generatecompilationpolicy [software or directory] [session?]"
    Examples = ["#{ISM::CommandLine::Default::Name} tools generatecompilationpolicy Yajl"]

end
