module ISM::Option::Security::History::Default
    ShortText = "-h"
    LongText = "history"
    Description = "Show protections recorded at installation."
    Usage = "#{ISM::CommandLine::Default::Name} security history <software> [...]"
    Examples = ["#{ISM::CommandLine::Default::Name} security history Bash"]
end
