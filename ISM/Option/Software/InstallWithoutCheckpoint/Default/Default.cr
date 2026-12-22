module ISM
    module Option
        class Software
            class InstallWithoutCheckpoint
                module Default

                    ShortText = "-iwc"
                    LongText = "installwithoutcheckpoint"
                    Description = "Start requested builds from scratch. Dependencies can resume. Save new checkpoints and record explicit requests in the plan."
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
