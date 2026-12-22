module ISM
    module Option
        class Software
            class Uninstall < CommandLine::Option

                def initialize
                    super(  Default::ShortText,
                            Default::LongText,
                            Default::Description,
                            usage: Default::Usage,
                            examples: Default::Examples,
                            minimumArguments: 1,
                            multiple: true)
                end

                def start
                    if ARGV.size == 2
                        showHelp
                    else
                        removalPlan = Ism.getExplicitUninstallPlan(requests: ARGV[2..-1].uniq)
                        ISM::Core::Notification.softwareList(neededSoftwares: removalPlan)
                        ISM::Core::Notification.uninstallationQuestion(removalPlan.size, includesUnneeded: false)

                        userAgreement = Ism.getUserAgreement

                        if userAgreement
                            Ism.uninstallSoftwares(removalPlan)
                        end
                    end
                rescue exception : ArgumentError
                    ISM::Core::Notification.error(message: exception.message.to_s, error: nil)
                    Ism.exitProgram(code: ISM::Core::ExitCode::UninstallationFailure)
                end

            end
        end
    end
end
