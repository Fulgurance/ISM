module ISM

    module Option

        class Software

            class Uninstall < CommandLine::Option

                module Default

                    ShortText = "-ui"
                    LongText = "uninstall"
                    Description = "Remove one or more installed softwares. Specify a version to select it explicitly."
                    Usage = "#{CommandLine::Default::Name} software uninstall [softwarename] ..."
                    Examples = Array(String){
                        "#{CommandLine::Default::Name} software uninstall Python",
                        "#{CommandLine::Default::Name} software uninstall Python-3.12.7",
                        "#{CommandLine::Default::Name} software uninstall Python Firefox"
                    }

                end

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
