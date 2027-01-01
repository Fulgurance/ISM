module ISM

    module Option

        class Settings

            class SetRecoveryPath

                module Default

                    Label = "Recovery path"

                    ShortText = "-sr"
                    LongText = "setrecoverypath"
                    Description = "Choose Automatic or an existing absolute directory for storage recovery."
                    Usage = "#{CommandLine::Default::Name} settings setrecoverypath [path]"
                    Examples = Array(String){"#{CommandLine::Default::Name} settings setrecoverypath /mnt/recovery"}

                end
            end
        end
    end
end
