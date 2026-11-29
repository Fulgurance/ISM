module ISM

    module Option

        class Settings

            class EnableChrootAutoDeployServices < CommandLine::Option

                module Default

                    ShortText = "-ecads"
                    LongText = "enablechrootautodeployservices"
                    Description = "Enable automatic service deployment for the chroot"
                    SetText = "Enabling automatic service deployment for the chroot"

                end

                def initialize
                    super(  Default::ShortText,
                            Default::LongText,
                            Default::Description)
                end

                def start
                    if ARGV.size == 2
                        Ism.settings.setChrootAutoDeployServices(true)
                        ISM::Core::Notification.runningProcess(Default::SetText)
                    end
                end

            end

        end
        
    end

end
