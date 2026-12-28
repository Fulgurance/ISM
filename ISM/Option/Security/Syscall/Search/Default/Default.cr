module ISM::Option::Security::Syscall::Search::Default

    ShortText = "-se"
    LongText = "search"
    Description = "Find calls by name or description."
    Usage = "#{ISM::CommandLine::Default::Name} security syscall search [query]"
    Examples = ["#{ISM::CommandLine::Default::Name} security syscall search wait"]

end
