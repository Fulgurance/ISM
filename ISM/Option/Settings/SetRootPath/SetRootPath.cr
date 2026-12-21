module ISM

    module Option

        class Settings

            class SetRootPath < CommandLine::Option

                module Default

                    ShortText = "-srp"
                    LongText = "setrootpath"
                    Description = "Set the installation root directory."
                    Usage = "#{CommandLine::Default::Name} settings setrootpath [path]"
                    Examples = Array(String){"#{CommandLine::Default::Name} settings setrootpath /mnt/ism"}
                    SetText = "Setting the root path to "

                end

                def initialize
                    super(  Default::ShortText,
                            Default::LongText,
                            Default::Description,
                            usage: Default::Usage,
                            examples: Default::Examples,
                            minimumArguments: 1)
                end

                def start
                    if ARGV.size == 2 || ARGV[2].empty?
                        showHelp
                    else
                        path = ARGV[2]

                        if path[-1] != '/'
                            path = "#{path}/"
                        end

                        Ism.settings.setRootPath(path)
                        ISM::Core::Notification.runningProcess("#{Default::SetText}#{path}")
                    end
                rescue ismFailure
                    ISM::Error.propagate(ismFailure)
                end

            end

        end
        
    end

end
