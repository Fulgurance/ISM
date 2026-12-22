module ISM
    module Option
        class Settings
            class Chroot
                class SetBugReportUrl
                    module Default
                        Label = "Bug report URL"

                        ShortText = "-sbru"
                        LongText = "setbugreporturl"
                        Description = "Set the bug report URL for the chroot."
                        Usage = "#{CommandLine::Default::Name} settings chroot setbugreporturl [bugreporturl]"
                        Examples = Array(String){"#{CommandLine::Default::Name} settings chroot setbugreporturl https://example.org/issues"}

                    end
                end
            end
        end
    end
end
