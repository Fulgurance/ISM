module ISM
    module Option
        class Security
            class Keyring
                class Add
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
                end
            end
        end
    end
end
