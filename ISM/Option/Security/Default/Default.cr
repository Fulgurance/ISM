module ISM
    module Option
        class Security
            module Default

                ShortText = "-sc"
                LongText = "security"
                Description = "Manage system security."
                Usage = "#{CommandLine::Default::Name} security [command]"
                Examples = Array(String){"#{CommandLine::Default::Name} security keyring list"}
                Options = Array(CommandLine::Option){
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
