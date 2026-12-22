module ISM
    module Option
        class Software
            class Install
                module Default

                    RebuildFailure = "Cannot rebuild %s"
                    Absent = "%s is not installed on this system."
                    InstallAction = "ism software install %s"
                    ShortText = "-i"
                    LongText = "install"
                    Description = "Install software and retain explicit requests in the plan."
                    Usage = "#{CommandLine::Default::Name} software install [softwarename] ..."
                    Examples = Array(String){
                        "#{CommandLine::Default::Name} software install Python",
                        "#{CommandLine::Default::Name} software install Python-3.13.0",
                        "#{CommandLine::Default::Name} software install Python Firefox",
                        "#{CommandLine::Default::Name} software install @ProgrammingLanguages-Main:Python"
                    }

                end
            end
        end
    end
end
