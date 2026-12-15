module ISM

    module Option

        class Settings

            class SetRootPath < CommandLine::Option

                module Default

                    ShortText = "-srp"
                    LongText = "setrootpath"
                    Description = "Set the default root path for software installation"
                    SetText = "Setting the root path to "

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
                        path = ARGV[2]

                        if path[-1] != '/'
                            path = "#{path}/"
                        end

                        Ism.settings.setRootPath(path)
                        ISM::Core::Notification.runningProcess("#{Default::SetText}#{path}")
                    end
                end

            end

        end
        
    end

end
