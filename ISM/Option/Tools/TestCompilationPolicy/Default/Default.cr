module ISM::Option::Tools::TestCompilationPolicy::Default

    ShortText = "-t"
    LongText = "testcompilationpolicy"
    Description = "Test a supplied policy or the port policy without installing software. Use withOption=Pass1 to select a pass. withEachOption varies one option at a time."
    Usage = "#{ISM::CommandLine::Default::Name} tools testcompilationpolicy [software] [policy?] [withOption=NAME] [withoutOption=NAME] [withEachOption]"
    Examples = ["#{ISM::CommandLine::Default::Name} tools testcompilationpolicy Yajl ./CompilationPolicy.inf"]

end
