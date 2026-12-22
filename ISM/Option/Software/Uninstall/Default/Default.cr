module ISM
    module Option
        class Software
            class Uninstall
                module Default

                    ShortText = "-ui"
                    LongText = "uninstall"
                    Description = "Remove one or more installed softwares. Specify a version to select it explicitly."
                    Usage = "#{CommandLine::Default::Name} software uninstall [softwarename] ..."
                    Examples = Array(String){
                        "#{CommandLine::Default::Name} software uninstall Python",
                        "#{CommandLine::Default::Name} software uninstall Python-3.12.7",
                        "#{CommandLine::Default::Name} software uninstall Python Firefox"
                    }

                end
            end
        end
    end
end
