module ISM

    module Option

        class Security

            class Keyring < CommandLine::Option

                module Default

                    ShortText = "-k"
                    LongText = "keyring"
                    Description = "Manage accepted software public keys."
                    Usage = "#{CommandLine::Default::Name} security keyring [command]"
                    Examples = Array(String){"#{CommandLine::Default::Name} security keyring list"}
                    Options = [ Keyring::List.new,
                                Keyring::Add.new,
                                Keyring::Delete.new] of CommandLine::Option

                end

                def initialize
                    super(  Default::ShortText,
                            Default::LongText,
                            Default::Description,
                            Default::Options,
                            usage: Default::Usage,
                            examples: Default::Examples)
                end

            end

        end

    end

end
