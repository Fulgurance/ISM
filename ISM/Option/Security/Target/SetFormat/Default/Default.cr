module ISM::Option::Security::Target::SetFormat::Default

    ShortText = "-sfo"
    LongText = "setformat"
    Description = "Allow only EROFS or SquashFS. Automatic restores both in that order."
    Usage = "ism security target dependencyintegrity setFormat <value>"
    Examples = ["ism security target dependencyintegrity setFormat squashfs"]
end
