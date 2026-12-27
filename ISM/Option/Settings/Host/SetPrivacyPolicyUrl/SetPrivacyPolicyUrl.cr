module ISM

    module Option

        class Settings

            class Host

                class SetPrivacyPolicyUrl < CommandLine::Option

                    def initialize
                        super(  Default::ShortText,
                                Default::LongText,
                                Default::Description,
                                usage: Default::Usage,
                                examples: Default::Examples,
                                minimumArguments: 1)
                    end

                    def start
                        previous = Ism.hostSettings.systemPrivacyPolicyUrl(forTarget: false)
                        Ism.hostSettings.setSystemPrivacyPolicyUrl(ARGV.last)
                        Core::Interface.setting(label: Default::Label, previous: previous, current: Ism.hostSettings.systemPrivacyPolicyUrl(forTarget: false), forTarget: false)
                    rescue ismFailure
                        ISM::Error.propagate(ismFailure)
                    end

                end
            end
        end
    end
end
