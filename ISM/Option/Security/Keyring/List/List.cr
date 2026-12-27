module ISM

    module Option

        class Security

            class Keyring

                class List < CommandLine::Option

                    def initialize
                        super(  Default::ShortText,
                                Default::LongText,
                                Default::Description,
                                usage: Default::Usage,
                                examples: Default::Examples)
                    end

                    # List accepted public keys.
                    # Example: list displays the current entry numbers used by delete.
                    alias View = ISM::Core::Display
                    alias Paint = ISM::Core::Colour::Default

                    def start
                        if ARGV.size != 3
                            showHelp
                            return
                        end

                        keyring = ISM::Core::Security::Keyring.new(targetPath: Ism.hostSettings.targetPath)

                        entries = keyring.entries

                        View.heading(text: Default::Heading)

                        if entries.empty?
                            puts Default::EmptyText
                            return
                        end

                        puts

                        widths = View.widths(6, 20, 45)
                        View.row(widths, {"Key", "Author", "Email"}, {Paint::Green, Paint::White, Paint::White})
                        entries.each_with_index do |entry, index|
                            puts
                            View.row(widths, {index + 1, entry.author, entry.email}, {Paint::Amber, Paint::Green, Paint::Lavender})
                            View.field(label: Core::Interface::Default::KeyUrl, value: entry.url, colour: Paint::Purple)
                        end
                        puts

                        rescue exception
                            ISM::Error.report(exception,
                                              message: exception.message || Default::Description,
                                              title: ISM::Option::Security::Keyring::List::Default::KeyringOperationFailedText)
                    end

                end
            end
        end
    end
end
