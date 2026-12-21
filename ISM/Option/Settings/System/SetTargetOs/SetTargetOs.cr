module ISM

    module Option

        class Settings

            class System

                class SetTargetOs < CommandLine::Option

                    module Default

                        ShortText = "-sto"
                        LongText = "settargetos"
                        Description = "Set the target operating system for the system."
                        Usage = "#{CommandLine::Default::Name} settings system settargetos [targetos]"
                        Examples = Array(String){"#{CommandLine::Default::Name} settings system settargetos linux"}
                        SetText = "Setting system target OS to "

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
                        Ism.settings.setSystemTargetOs(ARGV.last)
                        ISM::Core::Notification.runningProcess("#{Default::SetText}#{ARGV.last}")
                    rescue ismFailure
                        ISM::Error.propagate(ismFailure)
                    end

                end

            end

        end

    end

end
