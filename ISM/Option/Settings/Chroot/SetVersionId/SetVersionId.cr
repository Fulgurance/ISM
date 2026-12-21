module ISM

    module Option

        class Settings

            class Chroot

                class SetVersionId < CommandLine::Option

                    module Default

                        ShortText = "-svi"
                        LongText = "setversionid"
                        Description = "Set the version ID for the chroot."
                        Usage = "#{CommandLine::Default::Name} settings chroot setversionid [versionid]"
                        Examples = Array(String){"#{CommandLine::Default::Name} settings chroot setversionid 1.0"}
                        SetText = "Setting chroot system version ID to "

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
                        Ism.settings.setChrootSystemVersionId(ARGV.last)
                        ISM::Core::Notification.runningProcess("#{Default::SetText}#{ARGV.last}")
                    rescue ismFailure
                        ISM::Error.propagate(ismFailure)
                    end

                end

            end

        end

    end

end
