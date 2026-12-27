module ISM::Option::Security::Set::Default
    ShortText = "-se"
    LongText = "set"
    Description = "Set Required, Automatic or Disabled."
    Usage = "#{ISM::CommandLine::Default::Name} security set <host|target> <protection> <state>"
    Examples = ["#{ISM::CommandLine::Default::Name} security set host vulnerabilitychecks automatic"]
end
