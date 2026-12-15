module ISM

    module Option

        class Security

            class Keyring

                class Add < CommandLine::Option

                    module Default

                        KeyringOperationFailedText = "Keyring operation failed"

                        ShortText = "-a"
                        LongText = "add"
                        Description = "Import a public key from a local INF file or a URL."
                        Usage = "#{CommandLine::Default::Name} security keyring add [path or url]"
                        Examples = Array(String){
                            "#{CommandLine::Default::Name} security keyring add ./PublicKey.inf",
                            "#{CommandLine::Default::Name} security keyring add https://example.org/PublicKey.inf"
                        }
                        ExistingText = "Public key already accepted."
                        AddedText = "Public key accepted."

                    end

                    def initialize
                        super(  Default::ShortText,
                                Default::LongText,
                                Default::Description,
                                usage: Default::Usage,
                                examples: Default::Examples,
                                minimumArguments: 1)
                    end

                    # Add a public key from a INF file or URL.
                    # Example: add ./PublicKey.inf accepts the description in that file.
                    def start
                        if ARGV.size != 4
                            showHelp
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
