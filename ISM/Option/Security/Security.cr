module ISM

    module Option

        class Security < CommandLine::Option

            module Default

                ShortText = "-sc"
                LongText = "security"
                Description = "Manage system security."
                Usage = "#{CommandLine::Default::Name} security [command]"
                Examples = Array(String){"#{CommandLine::Default::Name} security keyring list"}
                Options = Array(CommandLine::Option){
                    Security::ShowVulnerabilities.new,
                    Security::Audit.new,
                    Security::Keyring.new,
                    Security::ShowSecurityMap.new,
                    Security::LockSystem.new,
                    Security::UnlockSystem.new
                }

            end

            def initialize
                super(  Default::ShortText,
                        Default::LongText,
                        Default::Description,
                        Default::Options,
                        usage: Default::Usage,
                        examples: Default::Examples)
            end

        end

    end

end
