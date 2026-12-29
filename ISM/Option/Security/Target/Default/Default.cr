module ISM::Option::Security::Target::Default

    ShortText = "-t"
    LongText = "target"
    Description = "Inspect and configure target protections."
    Usage = "ism security target [protection] [action]"
    Examples = ["ism security target dependencyintegrity"]
    Options = Array(ISM::CommandLine::Option){SetState.new, SetFallback.new, ResetFallback.new, SetImplementation.new, AddAlternative.new, RemoveAlternative.new, SetAttachment.new, AddAttachment.new, RemoveAttachment.new, SetFormat.new, AddFormat.new, RemoveFormat.new, Reset.new}
end
