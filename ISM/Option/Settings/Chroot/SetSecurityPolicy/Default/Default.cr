module ISM
    module Option
        class Settings
            class Chroot
                class SetSecurityPolicy
                    module Default
                        Label = "Security policy"

                        ShortText = "-sp"
                        LongText = "setsecuritypolicy"
                        Description = "Set the chroot security policy to disabled, permissive, interactive or strict."
                        Usage = "#{CommandLine::Default::Name} settings chroot setsecuritypolicy [policy]"
                        Examples = Array(String){"#{CommandLine::Default::Name} settings chroot setsecuritypolicy strict"}

                    end
                end
            end
        end
    end
end
