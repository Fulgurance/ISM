module ISM

    module Option

        class Settings

            class Target

                class SetBugReportUrl

                    module Default

                        Label = "Bug report URL"

                        ShortText = "-sbru"
                        LongText = "setbugreporturl"
                        Description = "Set the bug report URL for the target."
                        Usage = "#{CommandLine::Default::Name} settings target setbugreporturl [bugreporturl]"
                        Examples = Array(String){"#{CommandLine::Default::Name} settings target setbugreporturl https://example.org/issues"}

                    end
                end
            end
        end
    end
end
