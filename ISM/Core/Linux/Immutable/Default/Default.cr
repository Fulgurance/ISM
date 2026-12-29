module ISM::Core::Linux::Immutable::Default

    Get = 0x80086601_u64
    Set = 0x40086602_u64
    Flag = 0x10
    Probe = ".immutable-"
    Unavailable = "The cache cannot enforce immutable file and directory attributes"
end
