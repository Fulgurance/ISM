lib LibC
    fun createCommandFile = memfd_create(name : Char*, flags : UInt) : Int

    # Linux child adoption and signalling through stable process descriptors.
    fun newOperationSession = setsid : Int32
    fun setChildSubreaper = prctl(option : Int, enabled : ULong, third : ULong, fourth : ULong, fifth : ULong) : Int
    fun openProcessDescriptor = pidfd_open(pid : PidT, flags : UInt) : Int
    fun signalProcessDescriptor = pidfd_send_signal(fd : Int, signal : Int, info : Void*, flags : UInt) : Int
    fun pauseInstallationCleanup = usleep(microseconds : UInt) : Int

    fun clearGroups = setgroups(count : SizeT, groups : UidT*) : Int
    fun restrictExec = prctl(option : Int, enabled : ULong, third : ULong, fourth : ULong, fifth : ULong) : Int

    #uid and gid
    fun setuid(id : UidT): Int
    fun getuid : UidT
    fun setgid(id : UidT): Int
    fun getgid : UidT

    #euid and egid
    fun setegid(id : UidT): Int
    fun seteuid(id : UidT): Int
    fun getegid : UidT
    fun geteuid : UidT

    #resuid and resgid
    fun setresgid(realId : UidT, effectiveId : UidT, savedId : UidT): Int
    fun setresuid(realId : UidT, effectiveId : UidT, savedId : UidT): Int
    fun getresgid : UidT
    fun getresuid : UidT

    #terminal window size
    struct TerminalWindowSize
        rows : UInt16
        columns : UInt16
        pixelWidth : UInt16
        pixelHeight : UInt16
    end

    fun deviceControl = ioctl(fd : Int, request : ULong, argument : Void*) : Int
    fun terminalLocale = newlocale(mask : Int, name : UInt8*, base : Void*) : Void*
    fun terminalUseLocale = uselocale(locale : Void*) : Void*
    fun terminalCellWidth = wcwidth(character : Int) : Int

    fun lremovexattr(path : Char*, name : Char*) : Int

    # Linux statx has a fixed 256-byte layout. The mount identifier starts at offset 0x90.
    struct MountInformation
        mask : UInt32
        fieldsBeforeMount : UInt8[140]
        mountId : UInt64
        remainingFields : UInt8[104]
    end

    fun mountInformation = statx(directory : Int, path : Char*, flags : Int, mask : UInt32, data : MountInformation*) : Int
    fun readMountAttribute = lgetxattr(path : Char*, name : Char*, value : UInt8*, size : SizeT) : SSizeT
    fun createMountAttribute = lsetxattr(path : Char*, name : Char*, value : UInt8*, size : SizeT, flags : Int) : Int
end
