module ISM
    module Option
        class Software
            class ShowExcludedDependencies
                module Default

                    ShortText = "-sed"
                    LongText = "showexcludeddependencies"
                    Description = "List locally excluded port dependencies by release and scope."
                    Usage = "#{CommandLine::Default::Name} software [name] showexcludeddependencies"
                    Examples = Array(String){
                        "#{CommandLine::Default::Name} software Libreoffice showexcludeddependencies",
                        "#{CommandLine::Default::Name} software Libreoffice-25.8.3-r2 showexcludeddependencies"
                    }

                end
            end
        end
    end
end
