module ISM::Core::Linux::FsVerity::Default

    Enable = 0x40806685_u64
    Measure = 0xc0046686_u64
    Version = 1_u32
    Sha512 = 2_u32
    NoAlgorithm = Errno.new(65) # Linux ENOPKG
    ProbePrefix = ".ism-verity-"
    ProbeMode = 0o600_u32
    ProbeFlags = LibC::O_CLOEXEC | LibC::O_NOFOLLOW | LibC::O_NONBLOCK
    ProbeBytes = 24
    Unsafe = "Expected a private regular file with a single link for fs-verity"
    EnableFailure = "Cannot enable fs-verity"
    MeasureFailure = "Cannot measure the protected file"
    Lost = "Expected fs-verity protection is missing"
    Mismatch = "Unexpected fs-verity digest or algorithm"
    ProbeFailure = "Cannot safely test fs-verity in %s"
    Writable = "The fs-verity probe remained writable"
end
