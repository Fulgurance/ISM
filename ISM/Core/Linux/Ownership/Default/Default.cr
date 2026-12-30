module ISM::Core::Linux::Ownership::Default

    PathFlags = 0o10000000 | LibC::O_NOFOLLOW | LibC::O_CLOEXEC
    EmptyPathNoFollow = 0x1000 | 0x100
    Failure = "Cannot change target ownership for %s"
    Limit = 256
end
