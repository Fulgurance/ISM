module ISM::Option::Security::Verify::Default
    ShortText = "-v"
    LongText = "verify"
    Description = "Verify installed files against authenticated installation records."
    Usage = "#{ISM::CommandLine::Default::Name} security verify [software ...]"
    Examples = ["#{ISM::CommandLine::Default::Name} security verify"]
end
