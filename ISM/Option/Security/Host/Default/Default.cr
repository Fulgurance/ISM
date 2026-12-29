module ISM::Option::Security::Host::Default

    ShortText = "-ho"
    LongText = "host"
    Description = "Inspect and configure host protections."
    Usage = "ism security host [protection] [action]"
    Examples = ["ism security host dependencyintegrity"]
    Options = Array(ISM::CommandLine::Option){SetState.new, SetFallback.new, ResetFallback.new, SetImplementation.new, AddAlternative.new, RemoveAlternative.new, SetAttachment.new, AddAttachment.new, RemoveAttachment.new, SetFormat.new, AddFormat.new, RemoveFormat.new, Reset.new}
end
