module ISM::Option::Tools::DetectCompilationPolicy::Default

    ShortText = "-d"
    LongText = "detectcompilationpolicy"
    Description = "Measure a temporary build without installing it. Use withOption=Pass1 to select a pass. withEachOption varies one option at a time."
    Usage = "#{ISM::CommandLine::Default::Name} tools detectcompilationpolicy [software] [withOption=NAME] [withoutOption=NAME] [withEachOption]"
    Examples = ["#{ISM::CommandLine::Default::Name} tools detectcompilationpolicy Yajl"]

end
