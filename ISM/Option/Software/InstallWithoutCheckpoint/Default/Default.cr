module ISM
    module Option
        class Software
            class InstallWithoutCheckpoint
                module Default

                    ShortText = "-iwc"
                    LongText = "installwithoutcheckpoint"
                    Description = "Skip checkpoint reuse and creation for requested builds. Dependencies follow normal settings."
                    Usage = "#{CommandLine::Default::Name} software installwithoutcheckpoint [softwarename] ..."
                    Examples = Array(String){
                        "#{CommandLine::Default::Name} software installwithoutcheckpoint Python",
                        "#{CommandLine::Default::Name} software installwithoutcheckpoint Python Firefox"
                    }

                end
            end
        end
    end
end
