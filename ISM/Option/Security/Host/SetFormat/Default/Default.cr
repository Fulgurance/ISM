module ISM::Option::Security::Host::SetFormat::Default

    ShortText = "-sfo"
    LongText = "setformat"
    Description = "Allow only EROFS or SquashFS. Automatic restores both in that order."
    Usage = "ism security host dependencyintegrity setFormat <value>"
    Examples = ["ism security host dependencyintegrity setFormat squashfs"]
end
