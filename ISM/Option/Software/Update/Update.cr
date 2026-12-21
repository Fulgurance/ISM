module ISM

    module Option

        class Software

            class Update < CommandLine::Option

                module Default

                    ShortText = "-u"
                    LongText = "update"
                    Description = "Review available updates for installed software and confirm the installation plan."
                    Usage = "#{CommandLine::Default::Name} software update"
                    Examples = Array(String){"#{CommandLine::Default::Name} software update"}
                    UpdateTitle = "Checking for available updates: "

                end

                def initialize
                    super(  Default::ShortText,
                            Default::LongText,
                            Default::Description,
                            usage: Default::Usage,
                            examples: Default::Examples)
                end

                def start
                    Ism.beginSecurityPlanning
                    print Default::UpdateTitle

                    Ism.requestedSoftwares = Ism.getSoftwaresToUpdate

                    #No update
                    if Ism.requestedSoftwares.empty?
                        ISM::Core::Notification.noUpdatesAvailable
                        Ism.exitProgram(code: ISM::Core::ExitCode::Success)
                    end


                    Ism.planVersionChanges(automatic: true)
                    neededSoftwares = Ism.getNeededSoftwares

                    Ism.cleanCalculationAnimation
                    ISM::Core::Notification.calculationDone
                    Ism.validateVersionChanges(plan: neededSoftwares)
                    Ism.verifyTaskCleanup(neededSoftwares)
                    Ism.approveSecurityPlan(plan: neededSoftwares)
                    installationStatuses = Ism.getInstallationSoftwareStatuses(softwares: neededSoftwares)
                    ISM::Core::Notification.softwareList(neededSoftwares: neededSoftwares, installationStatuses: installationStatuses)
                    ISM::Core::Notification.updateQuestion(neededSoftwares.size)

                    userAgreement = Ism.getUserAgreement

                    if userAgreement
                        Ism.startInstallationProcess(neededSoftwares)
                    end
                rescue exception : ArgumentError
                    ISM::Core::Notification.error(message: exception.message.to_s, error: nil)
                    Ism.exitProgram(code: ISM::Core::ExitCode::UpdateFailure)
                end

            end

        end
        
    end

end
