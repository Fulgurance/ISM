module ISM

    module Option

        class Security

            class Keyring

                class Add < CommandLine::Option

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

                        keyring = ISM::Core::Security::Keyring.new(targetPath: Ism.hostSettings.targetPath)

                        entry = ISM::Core::Security::Keyring.importPublicKey(source: ARGV[3])
                        added = keyring.addEntries(newEntries: [entry])

                        if added == 0
                            puts Default::ExistingText
                            return
                        end

                        Core::Display.heading(text: Core::Interface::Default::Keyring)
                        Core::Notification.keyringPublicKey(entry: entry, number: keyring.entries.index { |item| item.url == entry.url }.try(&.succ))
                        Core::Interface.field(label: Core::Interface::Default::Status, value: Core::Interface::Default::Added, colour: Core::Colour::Default::Green)

                        rescue exception
                            ISM::Error.report(exception,
                                              message: exception.message || Default::Description,
                                              title: ISM::Option::Security::Keyring::Add::Default::KeyringOperationFailedText)
                    end

                end
            end
        end
    end
end
