module ISM

    module Option

        class Security

            class Keyring < CommandLine::Option

                module Default

                    UnknownKeyringOptionText = "Unknown keyring option %s"

                    ShortText = "-k"
                    LongText = "keyring"
                    Description = "Manage accepted software public keys"
                    Options = [ Keyring::List.new,
                                Keyring::Add.new,
                                Keyring::Delete.new] of CommandLine::Option

                end

                def initialize
                    super(  Default::ShortText,
                            Default::LongText,
                            Default::Description,
                            Default::Options)
                end

                # Runs the matching subcommand or displays this command's help.
                # Example: keyring list dispatches to List.
                def start
                    argument = ARGV[2]?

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

                    ISM::Core::Notification.error((ISM::Option::Security::Keyring::Default::UnknownKeyringOptionText % {argument.inspect}), nil)
                    showHelp
                end

            end

        end

    end

end
