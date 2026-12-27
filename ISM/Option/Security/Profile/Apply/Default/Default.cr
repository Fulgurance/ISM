module ISM::Option::Security::Profile::Apply::Default
    ShortText = "-a"
    LongText = "apply"
    Description = "Copy a saved policy into a configuration."
    Usage = "#{ISM::CommandLine::Default::Name} security profile apply <name> <host|target>"
    Examples = ["#{ISM::CommandLine::Default::Name} security profile apply Workstation target"]
end
