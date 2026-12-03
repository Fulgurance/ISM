module ISM

    module Option

        class Security

            class Keyring

                class Add < CommandLine::Option

                    module Default

                        KeyringOperationFailedText = "Keyring operation failed"

                        ShortText = "-a"
                        LongText = "add"
                        Description = "Add a public key from a JSON file or URL"
                        Usage = "Usage: #{CommandLine::Default::Name} security keyring #{LongText} <PublicKey.json or URL>"
                        ExistingText = "Public key already accepted."
                        AddedText = "Public key accepted."

                    end

                    def initialize
                        super(  Default::ShortText,
                                Default::LongText,
                                Default::Description)
                    end

                    # Add a public key from a JSON file or URL.
                    # Example: add ./PublicKey.json accepts the description in that file.
                    def start
                        if ARGV.size != 4
                            puts Default::Usage
                            return
                        end

                        keyring = ISM::Core::Security::Keyring.new(rootPath: Ism.settings.rootPath)

                        entry = ISM::Core::Security::Keyring.importPublicKey(source: ARGV[3])
                        added = keyring.addEntries(newEntries: [entry])

                        if added == 0
                            puts Default::ExistingText
                            return
                        end

                        ISM::Core::Notification.runningProcess(Default::AddedText)
                        ISM::Core::Notification.keyringPublicKey(entry: entry)

                        rescue exception
                            ISM::Error.show(className: "ISM::Option::Security::Keyring::Add",
                                            functionName: "start",
                                            errorTitle: ISM::Option::Security::Keyring::Add::Default::KeyringOperationFailedText,
                                            error: exception.message || Default::Description,
                                            exception: exception)
                    end

                end

            end

        end

    end

end
