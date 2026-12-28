module ISM::Option::Security::Syscall::Show::Default

    ShortText = "-s"
    LongText = "show"
    Description = "Describe a native system call."
    Usage = "#{ISM::CommandLine::Default::Name} security syscall show [name or number]"
    Examples = ["#{ISM::CommandLine::Default::Name} security syscall show wait4"]

end
