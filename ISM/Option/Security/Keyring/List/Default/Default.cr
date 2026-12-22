module ISM
    module Option
        class Security
            class Keyring
                class List
                    module Default
                        Heading = "Public keys"

                        KeyringOperationFailedText = "Keyring operation failed"

                        ShortText = "-l"
                        LongText = "list"
                        Description = "List accepted public keys and their numbers."
                        Usage = "#{CommandLine::Default::Name} security keyring list"
                        Examples = Array(String){"#{CommandLine::Default::Name} security keyring list"}
                        EmptyText = "The keyring is empty."

                    end
                end
            end
        end
    end
end
