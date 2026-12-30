module ISM::Core::Linux::Metadata::Default

    Directories = %w(/usr/lib64 /usr/lib/x86_64-linux-gnu /lib/x86_64-linux-gnu /usr/lib /lib64 /lib)
    Failure = "Cannot securely apply file metadata to %s"
    Unavailable = "Cannot load metadata implementation %s"
    ReadFlags = LibC::O_RDONLY | LibC::O_NOFOLLOW | LibC::O_CLOEXEC | LibC::O_NONBLOCK
    Descriptors = "/proc/self/fd"
end
