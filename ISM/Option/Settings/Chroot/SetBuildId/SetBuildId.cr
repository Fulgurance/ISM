module ISM

    module Option

        class Settings

            class Chroot

                class SetBuildId < CommandLine::Option

                    module Default

                        ShortText = "-sbi"
                        LongText = "setbuildid"
                        Description = "Set the build ID for the chroot."
                        Usage = "#{CommandLine::Default::Name} settings chroot setbuildid [buildid]"
                        Examples = Array(String){"#{CommandLine::Default::Name} settings chroot setbuildid 20261215"}
                        SetText = "Setting chroot system build id to "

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
                        Ism.settings.setChrootSystemBuildId(ARGV.last)
                        ISM::Core::Notification.runningProcess("#{Default::SetText}#{ARGV.last}")
                    rescue ismFailure
                        ISM::Error.propagate(ismFailure)
                    end

                end

            end

        end

    end

end
