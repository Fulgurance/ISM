module ISM
    module Option
        class Software
            class ExcludeDependency
                module Default

                    ShortText = "-ed"
                    LongText = "excludedependency"
                    Description = "Skip a mandatory port dependency for this software or release. This can break builds or installed software."
                    Usage = "#{CommandLine::Default::Name} software [name] excludedependency [dependency]"
                    Examples = Array(String){
                        "#{CommandLine::Default::Name} software Libreoffice excludedependency Postgresql",
                        "#{CommandLine::Default::Name} software Libreoffice-25.8.3-r2 excludedependency Postgresql"
                    }

                end
            end
        end
    end
end
