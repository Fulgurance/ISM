module ISM::Option::Security::Profile::Delete::Default
    ShortText = "-d"
    LongText = "delete"
    Description = "Delete a snapshot without changing active settings."
    Usage = "#{ISM::CommandLine::Default::Name} security profile delete <name>"
    Examples = ["#{ISM::CommandLine::Default::Name} security profile delete Workstation"]
end
