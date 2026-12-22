module ISM
    module Option
        class Security
            class Keyring
                class Delete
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
                end
            end
        end
    end
end
