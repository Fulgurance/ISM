lib LibC
    # Linux UAPI linux/fsverity.h. All reserved fields must remain zero.
    struct FsVerityEnable
        version : UInt32
        algorithm : UInt32
        blockSize : UInt32
        saltSize : UInt32
        saltPointer : UInt64
        signatureSize : UInt32
        padding : UInt32
        signaturePointer : UInt64
        reserved : UInt64[11]
    end

    # FS_IOC_MEASURE_VERITY encodes only the four-byte header in its request.
    struct FsVerityDigest
        algorithm : UInt16
        size : UInt16
        digest : UInt8[64]
    end
end
