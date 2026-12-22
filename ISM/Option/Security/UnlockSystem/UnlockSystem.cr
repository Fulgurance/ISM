module ISM
    module Option
        class Security
            class UnlockSystem < CommandLine::Option

                def initialize
                    super(  Default::ShortText,
                            Default::LongText,
                            Default::Description,
                            usage: Default::Usage,
                            examples: Default::Examples)
                end

                def start
                    if ARGV.size == 2
                        ISM::Core::Security.setSystemAccess(commandLine: Ism, explicitRequest: true, locked: false)
                        Core::Display.heading(text: Core::Interface::Default::Access)
                        Core::Interface.field(label: Core::Interface::Default::Status, value: Core::Interface::Default::AccessUnlocked, colour: Core::Colour::Default::Amber)
                    end
                rescue ismFailure
                    ISM::Error.propagate(ismFailure)
                end

            end
        end
    end
end
