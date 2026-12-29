module ISM::Option::Security::Target::RemoveFormat::Default

    ShortText = "-rfo"
    LongText = "removeformat"
    Description = "Exclude an image format. Keep at least one."
    Usage = "ism security target dependencyintegrity removeFormat <value>"
    Examples = ["ism security target dependencyintegrity removeFormat squashfs"]
end
