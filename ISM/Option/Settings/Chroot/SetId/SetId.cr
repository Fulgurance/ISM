module ISM
    module Option
        class Settings
            class Chroot
                class SetId < CommandLine::Option

                    def initialize
                        super(  Default::ShortText,
                                Default::LongText,
                                Default::Description,
                                usage: Default::Usage,
                                examples: Default::Examples,
                                minimumArguments: 1)
                    end

                    def start
                        previous = Ism.settings.targetSecuritySettings.systemId
                        Ism.settings.setChrootSystemId(ARGV.last)
                        Core::Interface.setting(label: Default::Label, previous: previous, current: Ism.settings.targetSecuritySettings.systemId, chroot: true)
                    rescue ismFailure
                        ISM::Error.propagate(ismFailure)
                    end

                end
            end
        end
    end
end
