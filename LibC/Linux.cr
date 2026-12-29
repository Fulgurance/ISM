lib LibC
    struct LinuxSystemName
        system : Char[65]
        node : Char[65]
        release : Char[65]
        version : Char[65]
        machine : Char[65]
        domain : Char[65]
    end

    # Linux LP64 statvfs layout. Only the leading capacity fields are consumed.
    struct LinuxVolume
        blockSize : UInt64
        fragmentSize : UInt64
        blocks : UInt64
        freeBlocks : UInt64
        availableBlocks : UInt64
        files : UInt64
        freeFiles : UInt64
        availableFiles : UInt64
        filesystemId : UInt64
        flags : UInt64
        remaining : UInt64[4]
    end

    fun linuxSystemName = uname(info : LinuxSystemName*) : Int
    fun openVolume = fstatvfs(fd : Int, info : LinuxVolume*) : Int
    fun linuxVolume = statvfs(path : Char*, info : LinuxVolume*) : Int
    fun makeDirectoryAt = mkdirat(directory : Int, path : Char*, mode : ModeT) : Int
end
