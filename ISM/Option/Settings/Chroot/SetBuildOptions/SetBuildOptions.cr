module ISM

    module Option

        class Settings

            class Chroot

                class SetBuildOptions < CommandLine::Option

                    module Default

                        ShortText = "-sbo"
                        LongText = "setbuildoptions"
                        Description = "Set the compiler flags for the chroot."
                        Usage = "#{CommandLine::Default::Name} settings chroot setbuildoptions [flags]"
                        Examples = Array(String){"#{CommandLine::Default::Name} settings chroot setbuildoptions \"-O2 -march=native -pipe\""}
                        SetText = "Setting chroot build options to "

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
                        Ism.settings.setChrootBuildOptions(ARGV.last)
                        ISM::Core::Notification.runningProcess("#{Default::SetText}#{ARGV.last}")
                    rescue ismFailure
                        ISM::Error.propagate(ismFailure)
                    end

                end

            end

        end

    end

end
