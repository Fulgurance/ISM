lib LibC
    struct LoopInfo64
        device : UInt64
        inode : UInt64
        special : UInt64
        offset : UInt64
        limit : UInt64
        number : UInt32
        encryption : UInt32
        keySize : UInt32
        flags : UInt32
        filename : UInt8[64]
        cryptName : UInt8[64]
        key : UInt8[32]
        init : UInt64[2]
    end

    struct LoopConfig
        fd : UInt32
        blockSize : UInt32
        info : LoopInfo64
        reserved : UInt64[8]
    end

    fun deviceMajor = gnu_dev_major(device : DevT) : UInt
    fun deviceMinor = gnu_dev_minor(device : DevT) : UInt
end
