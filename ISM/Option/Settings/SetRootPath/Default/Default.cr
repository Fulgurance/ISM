module ISM
    module Option
        class Settings
            class SetRootPath
                module Default
                    Label = "Root path"

                    ShortText = "-srp"
                    LongText = "setrootpath"
                    Description = "Set the installation root directory."
                    Usage = "#{CommandLine::Default::Name} settings setrootpath [path]"
                    Examples = Array(String){"#{CommandLine::Default::Name} settings setrootpath /mnt/ism"}

                end
            end
        end
    end
end
