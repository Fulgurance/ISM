module ISM::Core::InstallationPlan::Default

    Header = "ISM-PLAN-1"
    Maximum = 128 * 1024 * 1024
    Entries = 65536
    Invalid = "Invalid installation plan"
    Order = IO::ByteFormat::LittleEndian
end
