module ISM

    module Option

        class Settings

            class Target

                class SetPrivacyPolicyUrl

                    module Default

                        Label = "Privacy policy URL"

                        ShortText = "-sppu"
                        LongText = "setprivacypolicyurl"
                        Description = "Set the privacy policy URL for the target."
                        Usage = "#{CommandLine::Default::Name} settings target setprivacypolicyurl [privacypolicyurl]"
                        Examples = Array(String){"#{CommandLine::Default::Name} settings target setprivacypolicyurl https://example.org/privacy"}

                    end
                end
            end
        end
    end
end
