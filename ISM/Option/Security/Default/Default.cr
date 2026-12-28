module ISM
    module Option
        class Security
            module Default

                ShortText = "-sc"
                LongText = "security"
                Description = "Manage system security."
                Usage = "#{CommandLine::Default::Name} security [command]"
                Examples = ["#{CommandLine::Default::Name} security show", "#{CommandLine::Default::Name} security show dependencyimages", "#{CommandLine::Default::Name} security profile list"]
                Options = Array(CommandLine::Option){
                    Security::Show.new,
                    Security::Set.new,
                    Security::Reset.new,
                    Security::History.new,
                    Security::Syscall.new,
                    Security::Profile.new,
                    Security::Audit.new,
                    Security::Verify.new,
                    Security::Keyring.new,
                    Security::LockSystem.new,
                    Security::UnlockSystem.new
                }

            end
        end
    end
end
