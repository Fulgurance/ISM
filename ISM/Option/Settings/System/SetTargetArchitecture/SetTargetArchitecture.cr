module ISM

    module Option

        class Settings

            class System

                class SetTargetArchitecture < CommandLine::Option

                    module Default

                        ShortText = "-star"
                        LongText = "settargetarchitecture"
                        Description = "Set the target architecture for the system."
                        Usage = "#{CommandLine::Default::Name} settings system settargetarchitecture [targetarchitecture]"
                        Examples = Array(String){"#{CommandLine::Default::Name} settings system settargetarchitecture x86_64"}
                        SetText = "Setting system target architecture to "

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
                        Ism.settings.setSystemTargetArchitecture(ARGV.last)
                        ISM::Core::Notification.runningProcess("#{Default::SetText}#{ARGV.last}")
                    rescue ismFailure
                        ISM::Error.propagate(ismFailure)
                    end

                end

            end

        end

    end

end
