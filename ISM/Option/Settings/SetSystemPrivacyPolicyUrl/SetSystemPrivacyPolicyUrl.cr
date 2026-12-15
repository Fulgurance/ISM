module ISM

    module Option

        class Settings

            class SetSystemPrivacyPolicyUrl < CommandLine::Option

                module Default

                    ShortText = "-ssppu"
                    LongText = "setsystemprivacypolicyurl"
                    Description = "Set the privacy policy url of the system to be installed"
                    SetText = "Setting the system privacy policy url to "

                end

                def initialize
                    super(  Default::ShortText,
                            Default::LongText,
                            Default::Description)
                end

                def start
                    if ARGV.size == 2
                        showHelp
                    else
                        Ism.settings.setSystemPrivacyPolicyUrl(ARGV[2])
                        ISM::Core::Notification.runningProcess("#{Default::SetText}#{ARGV[2]}")
                    end
                end

            end

        end
        
    end

end
