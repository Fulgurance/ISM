module ISM::Option::Security::Show::Default
    ShortText = "-s"
    LongText = "show"
    Description = "Display policy values or explain one protection."
    Usage = "#{ISM::CommandLine::Default::Name} security show [protection]"
    Examples = ["#{ISM::CommandLine::Default::Name} security show dependencyintegrity"]
end
