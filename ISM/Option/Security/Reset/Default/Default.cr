module ISM::Option::Security::Reset::Default
    ShortText = "-r"
    LongText = "reset"
    Description = "Restore minimal defaults."
    Usage = "#{ISM::CommandLine::Default::Name} security reset <host|target> [protection]"
    Examples = ["#{ISM::CommandLine::Default::Name} security reset target"]
end
