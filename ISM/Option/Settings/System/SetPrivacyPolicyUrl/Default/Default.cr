module ISM
    module Option
        class Settings
            class System
                class SetPrivacyPolicyUrl
                    module Default
                        Label = "Privacy policy URL"

                        ShortText = "-sppu"
                        LongText = "setprivacypolicyurl"
                        Description = "Set the privacy policy URL for the system."
                        Usage = "#{CommandLine::Default::Name} settings system setprivacypolicyurl [privacypolicyurl]"
                        Examples = Array(String){"#{CommandLine::Default::Name} settings system setprivacypolicyurl https://example.org/privacy"}

                    end
                end
            end
        end
    end
end
