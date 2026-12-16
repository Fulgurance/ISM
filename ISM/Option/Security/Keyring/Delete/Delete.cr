module ISM

    module Option

        class Security

            class Keyring

                class Delete < CommandLine::Option

                    module Default

                        EnterAPositiveEntryNumberText = "Enter a positive entry number. %s"
                        KeyringOperationFailedText = "Keyring operation failed"

                        ShortText = "-d"
                        LongText = "delete"
                        Description = "Delete a key by its number. Run #{CommandLine::Default::Name} security keyring list first."
                        Usage = "#{CommandLine::Default::Name} security keyring delete [number]"
                        Examples = Array(String){"#{CommandLine::Default::Name} security keyring delete 2"}
                        IndexInstructions = "Run #{CommandLine::Default::Name} security keyring list first. If the key is shown as [2], enter 2."
                        MissingText = "No accepted public key at entry "
                        DeletedText = "Public key deleted."

                    end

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

                        keyring = ISM::Core::Security::Keyring.new(rootPath: Ism.settings.rootPath)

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

                        ISM::Core::Notification.runningProcess(Default::DeletedText)
                        ISM::Core::Notification.keyringPublicKey(entry: removed)

                        rescue exception
                            ISM::Error.show(className: "ISM::Option::Security::Keyring::Delete",
                                            functionName: "start",
                                            errorTitle: ISM::Option::Security::Keyring::Delete::Default::KeyringOperationFailedText,
                                            error: exception.message || Default::Description,
                                            exception: exception)
                    end

                end

            end

        end

    end

end
