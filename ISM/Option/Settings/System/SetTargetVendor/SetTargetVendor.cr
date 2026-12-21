module ISM

    module Option

        class Settings

            class System

                class SetTargetVendor < CommandLine::Option

                    module Default

                        ShortText = "-stv"
                        LongText = "settargetvendor"
                        Description = "Set the target vendor for the system."
                        Usage = "#{CommandLine::Default::Name} settings system settargetvendor [targetvendor]"
                        Examples = Array(String){"#{CommandLine::Default::Name} settings system settargetvendor pc"}
                        SetText = "Setting system target vendor to "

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
                        Ism.settings.setSystemTargetVendor(ARGV.last)
                        ISM::Core::Notification.runningProcess("#{Default::SetText}#{ARGV.last}")
                    rescue ismFailure
                        ISM::Error.propagate(ismFailure)
                    end

                end

            end

        end

    end

end
