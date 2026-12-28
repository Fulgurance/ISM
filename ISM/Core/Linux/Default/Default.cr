module ISM::Core::Linux::Default

    CurrentDirectory = -100
    DirectoryFlags = LibC::O_RDONLY | LibC::O_NOFOLLOW | LibC::O_CLOEXEC | LibC::O_NONBLOCK | 0o200000
    PrivateMode = 0o700_u32
    DirectoryFailure = "Cannot securely prepare directory %s"
    ArchitectureFailure = "Cannot determine host architecture"
    CapacityFailure = "Cannot determine filesystem capacity for %s"
    BytesPerKiB = 1024_i64
end
