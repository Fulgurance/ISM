lib LibC
    fun ismUnmount = umount2(target : Char*, flags : Int) : Int
    fun ismStatfs = fstatfs(fd : Int, result : Void*) : Int
    fun ismMount = mount(source : Char*, target : Char*, filesystem : Char*, flags : ULong, options : Char*) : Int

    # Linux dm_ioctl header followed by space for one dm_target_versions record.
    struct VerityTargetQuery
        major : UInt32
        minor : UInt32
        patch : UInt32
        bytes : UInt32
        start : UInt32
        header : UInt8[28]
        name : UInt8[128]
        remainder : UInt8[136]
        result : UInt8[64]
    end

    fun ismUnshare = unshare(flags : Int32) : Int32
    fun ismSetns = setns(fd : Int32, flags : Int32) : Int32
end
