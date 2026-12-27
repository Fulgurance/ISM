module ISM

    module Option

        class Settings

            class Host

                class SetPrivacyPolicyUrl

                    module Default

                        Label = "Privacy policy URL"

                        ShortText = "-sppu"
                        LongText = "setprivacypolicyurl"
                        Description = "Set the privacy policy URL for the host."
                        Usage = "#{CommandLine::Default::Name} settings host setprivacypolicyurl [privacypolicyurl]"
                        Examples = Array(String){"#{CommandLine::Default::Name} settings host setprivacypolicyurl https://example.org/privacy"}

                    end
                end
            end
        end
    end
end
