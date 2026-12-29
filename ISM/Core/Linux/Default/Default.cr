module ISM::Core::Linux::Default

    VerityAlgorithm = "sha512"
    VerityDigestBytes = 64
    VeritySaltBytes = 32
    VerityBlock = 4096

    MountDataLimit = 4096
    Overlay = "overlay"
    ReadOnlyLayers = 7_u64 # MS_RDONLY | MS_NOSUID | MS_NODEV
    LowerDirectories = "lowerdir="
    LayerName = /\A[0-9]+\z/
    MapperQuery = 0xc138fd11_u64 # DM_GET_TARGET_VERSION
    MapperHeader = 312_u32
    MapperVersion = 4_u32
    TargetName = "verity"
    TargetOffset = 16
    TargetFailure = "Unable to query the dm-verity target"
    CurrentDirectory = -100
    DirectoryFlags = LibC::O_RDONLY | LibC::O_NOFOLLOW | LibC::O_CLOEXEC | LibC::O_NONBLOCK | 0o200000
    PrivateMode = 0o700_u32
    DirectoryFailure = "Cannot securely prepare directory %s"
    ArchitectureFailure = "Cannot determine host architecture"
    CapacityFailure = "Cannot determine filesystem capacity for %s"
    BytesPerKiB = 1024_i64
end
