module ISM

    module Option

        class Settings

            class SetTargetPath

                module Default

                    Label = "Target path"

                    ShortText = "-st"
                    LongText = "settargetpath"
                    Description = "Set the target path for installation."
                    Usage = "#{CommandLine::Default::Name} settings settargetpath [path]"
                    Examples = Array(String){"#{CommandLine::Default::Name} settings settargetpath /mnt/ism"}

                end
            end
        end
    end
end
