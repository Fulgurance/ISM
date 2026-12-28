module ISM::Core::FileWorker::Default

    Program = "/usr/lib/ism/ism-file-worker"
    Missing = "Install the root-owned ISM file worker at #{Program} and check kernel support"
    Parallel = 4
    Failed = "Restricted file transfer failed for %s"
    Unsafe = "Unsafe workspace file %s"
    Flags = LibC::O_NOFOLLOW | LibC::O_CLOEXEC | LibC::O_NONBLOCK
    Directory = Flags | ISM::Integrity::Default::DirectoryFlag
    Create = Flags | LibC::O_WRONLY | LibC::O_CREAT | LibC::O_EXCL
    Prefix = ".ism-stage-"

end
