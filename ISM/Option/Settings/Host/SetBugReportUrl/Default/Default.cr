module ISM

    module Option

        class Settings

            class Host

                class SetBugReportUrl

                    module Default

                        Label = "Bug report URL"

                        ShortText = "-sbru"
                        LongText = "setbugreporturl"
                        Description = "Set the bug report URL for the host."
                        Usage = "#{CommandLine::Default::Name} settings host setbugreporturl [bugreporturl]"
                        Examples = Array(String){"#{CommandLine::Default::Name} settings host setbugreporturl https://example.org/issues"}

                    end
                end
            end
        end
    end
end
