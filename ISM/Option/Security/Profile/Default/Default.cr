module ISM::Option::Security::Profile::Default
    ShortText = "-p"
    LongText = "profile"
    Description = "Manage independent security snapshots."
    Usage = "#{ISM::CommandLine::Default::Name} security profile [command]"
    Examples = ["#{ISM::CommandLine::Default::Name} security profile list"]
    Options = Array(ISM::CommandLine::Option){Profile::List.new, Profile::Show.new, Profile::Save.new, Profile::Apply.new, Profile::Delete.new}
end
