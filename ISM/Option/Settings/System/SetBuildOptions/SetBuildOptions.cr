module ISM

    module Option

        class Settings

            class System

                class SetBuildOptions < CommandLine::Option

                    module Default

                        ShortText = "-sbo"
                        LongText = "setbuildoptions"
                        Description = "Set the compiler flags for the system."
                        Usage = "#{CommandLine::Default::Name} settings system setbuildoptions [flags]"
                        Examples = Array(String){"#{CommandLine::Default::Name} settings system setbuildoptions \"-O2 -march=native -pipe\""}
                        SetText = "Setting build options to "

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
                        Ism.settings.setBuildOptions(ARGV.last)
                        ISM::Core::Notification.runningProcess("#{Default::SetText}#{ARGV.last}")
                    rescue ismFailure
                        ISM::Error.propagate(ismFailure)
                    end

                end

            end

        end

    end

end
