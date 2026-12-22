module ISM
    module Option
        class Software
            class RestoreDependency
                module Default

                    ShortText = "-rsd"
                    LongText = "restoredependency"
                    Description = "Remove a local exclusion in the same scope where it was created."
                    Usage = "#{CommandLine::Default::Name} software [name] restoredependency [dependency]"
                    Examples = Array(String){
                        "#{CommandLine::Default::Name} software Libreoffice restoredependency Postgresql",
                        "#{CommandLine::Default::Name} software Libreoffice-25.8.3-r2 restoredependency Postgresql"
                    }

                end
            end
        end
    end
end
