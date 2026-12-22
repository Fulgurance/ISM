module ISM
    module Option
        class Settings
            class System
                class SetBugReportUrl
                    module Default
                        Label = "Bug report URL"

                        ShortText = "-sbru"
                        LongText = "setbugreporturl"
                        Description = "Set the bug report URL for the system."
                        Usage = "#{CommandLine::Default::Name} settings system setbugreporturl [bugreporturl]"
                        Examples = Array(String){"#{CommandLine::Default::Name} settings system setbugreporturl https://example.org/issues"}

                    end
                end
            end
        end
    end
end
