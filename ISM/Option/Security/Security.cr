module ISM

    module Option

        class Security < CommandLine::Option

            module Default

                UnknownSecurityOptionText = "Unknown security option %s"

                ShortText = "-sc"
                LongText = "security"
                Description = "Manage system security"
                Options = Array(CommandLine::Option){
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
                        Default::Options)
            end

            # Runs the matching subcommand or displays this command's help.
            # Example: security keyring dispatches to Keyring.
            def start
                argument = ARGV[1]?

                if !argument
                    showHelp
                    return
                end

                @options.each do |option|
                    if argument == option.shortText || argument == option.longText
                        option.start
                        return
                    end
                end

                ISM::Core::Notification.error((ISM::Option::Security::Default::UnknownSecurityOptionText % {argument.inspect}), nil)
                showHelp
            end

        end

    end

end
