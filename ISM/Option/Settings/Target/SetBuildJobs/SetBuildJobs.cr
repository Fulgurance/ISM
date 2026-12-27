module ISM

    module Option

        class Settings

            class Target

                class SetBuildJobs < CommandLine::Option

                    def initialize
                        super(  Default::ShortText,
                                Default::LongText,
                                Default::Description,
                                usage: Default::Usage,
                                examples: Default::Examples,
                                minimumArguments: 1)
                    end

                    def start
                        previous = Ism.settings.targetSecuritySettings.buildJobs
                        Ism.settings.setTargetBuildJobs(ARGV.last)
                        Core::Interface.setting(label: Default::Label, previous: previous, current: Ism.settings.targetSecuritySettings.buildJobs, forTarget: true)
                    rescue ismFailure
                        ISM::Error.propagate(ismFailure)
                    end

                end
            end
        end
    end
end
