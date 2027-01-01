module ISM::Core::FileWorker::Default

    Missing = "Cannot start the local file transfer task. Check kernel support and the matching ISM sources"
    Parallel = 4
    Failed = "Restricted file transfer failed for %s"
    Unsafe = "Unsafe workspace file %s"
    Flags = LibC::O_NOFOLLOW | LibC::O_CLOEXEC | LibC::O_NONBLOCK
    Directory = Flags | ISM::Integrity::Default::DirectoryFlag
    Create = Flags | LibC::O_WRONLY | LibC::O_CREAT | LibC::O_EXCL
    Prefix = ".ism-stage-"

end
