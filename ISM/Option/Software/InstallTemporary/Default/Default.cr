module ISM
    module Option
        class Software
            class InstallTemporary
                module Default

                    ShortText = "-it"
                    LongText = "installtemporary"
                    Description = "Install without retaining a new request. Plan cleanup may remove unused software."
                    Usage = "#{CommandLine::Default::Name} software installtemporary [softwarename] ..."
                    Examples = Array(String){
                        "#{CommandLine::Default::Name} software installtemporary Python",
                        "#{CommandLine::Default::Name} software installtemporary Python Firefox"
                    }

                end
            end
        end
    end
end
