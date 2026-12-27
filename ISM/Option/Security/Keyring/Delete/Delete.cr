module ISM

    module Option

        class Security

            class Keyring

                class Delete < CommandLine::Option

                    def initialize
                        super(  Default::ShortText,
                                Default::LongText,
                                Default::Description,
                                usage: Default::Usage,
                                examples: Default::Examples,
                                minimumArguments: 1)
                    end

                    # Delete a public key by its number from keyring list.
                    # Example: delete 2 removes the second entry shown by list.
                    def start
                        if ARGV.size != 4
                            showHelp
                            puts Default::IndexInstructions
                            return
                        end

                        keyring = ISM::Core::Security::Keyring.new(targetPath: Ism.hostSettings.targetPath)

                        number = ARGV[3].to_i?

                        if !number || number < 1
                            ISM::Core::Notification.error((ISM::Option::Security::Keyring::Delete::Default::EnterAPositiveEntryNumberText % {Default::IndexInstructions}), nil)
                            Ism.exitProgram(code: ISM::Core::ExitCode::InvalidArgument)
                        end

                        removed = keyring.deleteEntry(number: number)

                        if !removed
                            ISM::Core::Notification.error("#{Default::MissingText}#{number}. #{Default::IndexInstructions}", nil)
                            Ism.exitProgram(code: ISM::Core::ExitCode::KeyringFailure)
                        end

                        Core::Display.heading(text: Core::Interface::Default::Keyring)
                        Core::Notification.keyringPublicKey(entry: removed, number: number)
                        Core::Interface.field(label: Core::Interface::Default::Status, value: Core::Interface::Default::Removed, colour: Core::Colour::Default::SoftRed)

                        rescue exception
                            ISM::Error.report(exception,
                                              message: exception.message || Default::Description,
                                              title: ISM::Option::Security::Keyring::Delete::Default::KeyringOperationFailedText)
                    end

                end
            end
        end
    end
end
