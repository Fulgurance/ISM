module ISM::Option::Security::Profile::Save::Default
    ShortText = "-sa"
    LongText = "save"
    Description = "Save a policy snapshot."
    Usage = "#{ISM::CommandLine::Default::Name} security profile save <name> <host|target>"
    Examples = ["#{ISM::CommandLine::Default::Name} security profile save Workstation host"]
end
