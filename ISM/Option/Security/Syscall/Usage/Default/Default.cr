module ISM::Option::Security::Syscall::Usage::Default

    ShortText = "-u"
    LongText = "usage"
    Description = "Find installed software granted a call."
    Usage = "#{ISM::CommandLine::Default::Name} security syscall usage [name]"
    Examples = ["#{ISM::CommandLine::Default::Name} security syscall usage wait4"]

end
