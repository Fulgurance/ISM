module ISM

    module Option

        class Security

            class Keyring

                class List < CommandLine::Option

                    module Default

                        KeyringOperationFailedText = "Keyring operation failed"

                        ShortText = "-l"
                        LongText = "list"
                        Description = "List accepted public keys and their numbers."
                        Usage = "#{CommandLine::Default::Name} security keyring list"
                        Examples = Array(String){"#{CommandLine::Default::Name} security keyring list"}
                        EmptyText = "The keyring is empty."

                    end

                    def initialize
                        super(  Default::ShortText,
                                Default::LongText,
                                Default::Description,
                                usage: Default::Usage,
                                examples: Default::Examples)
                    end

                    # List accepted public keys.
                    # Example: list displays the current entry numbers used by delete.
                    def start
                        if ARGV.size != 3
                            showHelp
                            return
                        end

                        keyring = ISM::Core::Security::Keyring.new(rootPath: Ism.settings.rootPath)

                        entries = keyring.entries

                        if entries.empty?
                            puts Default::EmptyText
                            return
                        end

                        puts

                        entries.each_with_index do |entry, index|
                            ISM::Core::Notification.keyringPublicKey(entry: entry, number: index + 1)

                            if index + 1 < entries.size
                                ISM::Core::Notification.separator
                            end
                        end

                        rescue exception
                            ISM::Error.show(className: "ISM::Option::Security::Keyring::List",
                                            functionName: "start",
                                            errorTitle: ISM::Option::Security::Keyring::List::Default::KeyringOperationFailedText,
                                            error: exception.message || Default::Description,
                                            exception: exception)
                    end

                end

            end

        end

    end

end
