module ISM
    module Option
        class Security
            class LockSystem < CommandLine::Option

                def initialize
                    super(  Default::ShortText,
                            Default::LongText,
                            Default::Description,
                            usage: Default::Usage,
                            examples: Default::Examples)
                end

                def start
                    if ARGV.size == 2
                        ISM::Core::Security.setSystemAccess(commandLine: Ism, explicitRequest: true, locked: true)
                        Core::Display.heading(text: Core::Interface::Default::Access)
                        Core::Interface.field(label: Core::Interface::Default::Status, value: Core::Interface::Default::AccessLocked, colour: Core::Colour::Default::Green)
                    end
                rescue ismFailure
                    ISM::Error.propagate(ismFailure)
                end

            end
        end
    end
end
