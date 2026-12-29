module ISM::Option::Security::Host::RemoveFormat::Default

    ShortText = "-rfo"
    LongText = "removeformat"
    Description = "Exclude an image format. Keep at least one."
    Usage = "ism security host dependencyintegrity removeFormat <value>"
    Examples = ["ism security host dependencyintegrity removeFormat squashfs"]
end
