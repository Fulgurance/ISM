module ISM
    module Option
        class Settings
            class Chroot
                class SetPrivacyPolicyUrl
                    module Default
                        Label = "Privacy policy URL"

                        ShortText = "-sppu"
                        LongText = "setprivacypolicyurl"
                        Description = "Set the privacy policy URL for the chroot."
                        Usage = "#{CommandLine::Default::Name} settings chroot setprivacypolicyurl [privacypolicyurl]"
                        Examples = Array(String){"#{CommandLine::Default::Name} settings chroot setprivacypolicyurl https://example.org/privacy"}

                    end
                end
            end
        end
    end
end
