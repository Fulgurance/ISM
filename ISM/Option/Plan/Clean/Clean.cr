module ISM

    module Option

        class Plan

            class Clean < CommandLine::Option

                module Default

                    ShortText = "-c"
                    LongText = "clean"
                    Description = "Review and remove unneeded software."
                    CannotClean = "Cleanup cannot start"
                    Reason = "ISM cannot determine what to keep without explicit requests or installed component providers."
                    Usage = "#{CommandLine::Default::Name} plan clean"
                    Examples = Array(String){"#{CommandLine::Default::Name} plan clean"}

                end

                def initialize
                    super(  shortText: Default::ShortText,
                            longText: Default::LongText,
                            description: Default::Description,
                            usage: Default::Usage,
                            examples: Default::Examples)
                end

                def start
                    ISM::Core::Notification.calculationTitle

                    unneededSoftwares = Ism.getUnneededSoftwares
                    Ism.requestedSoftwares = unneededSoftwares

                    Ism.cleanCalculationAnimation
                    ISM::Core::Notification.calculationDone

                    if unneededSoftwares.size > 0
                        ISM::Core::Notification.softwareList(neededSoftwares: unneededSoftwares)
                        ISM::Core::Notification.uninstallationQuestion(softwareNumber: unneededSoftwares.size)

                        userAgreement = Ism.getUserAgreement

                        if userAgreement
                            Ism.uninstallSoftwares(softwares: unneededSoftwares)
                            ISM::Software::InstallationCheckpoint.cleanObsolete
                        end
                    else
                        ISM::Software::InstallationCheckpoint.cleanObsolete
                        ISM::Core::Notification.noCleaningRequired
                    end
                rescue exception : ArgumentError
                    Ism.cleanCalculationAnimation
                    if exception.message == CommandLine::Default::InstalledRemovalNoRoots
                        Core::Interface.problem(title: Default::CannotClean, message: Default::Reason, action: Plan::Default::ShowUsage)
                    else
                        ISM::Core::Notification.error(message: exception.message.to_s, error: nil)
                    end
                    Ism.exitProgram(code: ISM::Core::ExitCode::CleanupFailure)
                end

            end

        end
        
    end

end
