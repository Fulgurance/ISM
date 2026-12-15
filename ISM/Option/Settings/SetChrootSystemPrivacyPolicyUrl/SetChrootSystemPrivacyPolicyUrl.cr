module ISM

    module Option

        class Settings

            class SetChrootSystemPrivacyPolicyUrl < CommandLine::Option

                module Default

                    ShortText = "-scsppu"
                    LongText = "setchrootsystemprivacypolicyurl"
                    Description = "Set the system privacy policy url of the system to be installed in the chroot"
                    SetText = "Setting the chroot system privacy policy url to "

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
                        Ism.settings.setChrootSystemPrivacyPolicyUrl(ARGV[2])
                        ISM::Core::Notification.runningProcess("#{Default::SetText}#{ARGV[2]}")
                    end
                end

            end

        end
        
    end

end
