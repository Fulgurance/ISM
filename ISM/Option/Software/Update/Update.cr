module ISM

    module Option

        class Software

            class Update < CommandLine::Option

                module Default

                    ShortText = "-u"
                    LongText = "update"
                    Description = "Apply available software updates"
                    UpdateTitle = "Checking for available updates: "

                end

                def initialize
                    super(  Default::ShortText,
                            Default::LongText,
                            Default::Description)
                end

                def start
                    print Default::UpdateTitle

                    Ism.requestedSoftwares = Ism.getSoftwaresToUpdate

                    #No update
                    if Ism.requestedSoftwares.empty?
                        ISM::Core::Notification.noUpdatesAvailable
                        Ism.exitProgram
                    end


                    Ism.planVersionChanges(automatic: true)
                    neededSoftwares = Ism.getNeededSoftwares

                    Ism.cleanCalculationAnimation
                    ISM::Core::Notification.calculationDone
                    Ism.validateVersionChanges(plan: neededSoftwares)
                    installationStatuses = Ism.getInstallationSoftwareStatuses(softwares: neededSoftwares)
                    ISM::Core::Notification.softwareList(neededSoftwares: neededSoftwares, installationStatuses: installationStatuses)
                    ISM::Core::Notification.updateQuestion(neededSoftwares.size)

                    userAgreement = Ism.getUserAgreement

                    if userAgreement
                        Ism.startInstallationProcess(neededSoftwares)
                    end
                rescue exception : ArgumentError
                    ISM::Core::Notification.error(message: exception.message.to_s, error: nil)
                    Ism.exitProgram(code: 1)
                end

            end

        end
        
    end

end
