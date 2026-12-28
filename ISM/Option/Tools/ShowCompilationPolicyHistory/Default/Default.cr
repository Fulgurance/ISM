module ISM::Option::Tools::ShowCompilationPolicyHistory::Default

    ShortText = "-s"
    LongText = "showcompilationpolicyhistory"
    Description = "List authenticated analysis sessions and their outcomes."
    Usage = "#{ISM::CommandLine::Default::Name} tools showcompilationpolicyhistory [software?]"
    Examples = ["#{ISM::CommandLine::Default::Name} tools showcompilationpolicyhistory Yajl"]

end
