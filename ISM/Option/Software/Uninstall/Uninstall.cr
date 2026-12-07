module ISM

    module Option

        class Software

            class Uninstall < CommandLine::Option

                module Default

                    ShortText = "-ui"
                    LongText = "uninstall"
                    Description = "Uninstall the specified software"

                end

                def initialize
                    super(  Default::ShortText,
                            Default::LongText,
                            Default::Description)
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
                    Ism.exitProgram(code: 1)
                end

            end

        end

    end

end
