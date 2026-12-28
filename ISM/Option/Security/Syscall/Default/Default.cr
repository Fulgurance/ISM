module ISM::Option::Security::Syscall::Default

    ShortText = "-sy"
    LongText = "syscall"
    Description = "Explore system calls and signed permissions."
    Usage = "#{ISM::CommandLine::Default::Name} security syscall [command]"
    Examples = ["#{ISM::CommandLine::Default::Name} security syscall search wait"]
    Options = Array(ISM::CommandLine::Option){Syscall::Search.new, Syscall::Show.new, Syscall::Usage.new}

end
