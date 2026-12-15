module ISM

    module Option

        class Settings

            class SetSystemVariantId < CommandLine::Option

                module Default

                    ShortText = "-ssvi"
                    LongText = "setsystemvariantid"
                    Description = "Set the variant id of the system to be installed"
                    SetText = "Setting the system variant id to "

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
                        Ism.settings.setSystemVariantId(ARGV[2])
                        ISM::Core::Notification.runningProcess("#{Default::SetText}#{ARGV[2]}")
                    end
                end

            end

        end
        
    end

end
