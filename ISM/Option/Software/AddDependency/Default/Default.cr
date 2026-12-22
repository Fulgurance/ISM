module ISM
    module Option
        class Software
            class AddDependency
                module Default

                    ShortText = "-ad"
                    LongText = "adddependency"
                    Description = "Require additional software locally for every release or one version."
                    Usage = "#{CommandLine::Default::Name} software [name] adddependency [dependency]"
                    Examples = Array(String){
                        "#{CommandLine::Default::Name} software Firefox adddependency Libxml2",
                        "#{CommandLine::Default::Name} software Icu-78.1.0 adddependency '@BaseLibraries-Main:Brotli>=1.0.0'"
                    }

                end
            end
        end
    end
end
