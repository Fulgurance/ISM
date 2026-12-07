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


                    neededSoftwares = Ism.getNeededSoftwares

                    Ism.cleanCalculationAnimation
                    ISM::Core::Notification.calculationDone
                    installationStatuses = Ism.getInstallationSoftwareStatuses(softwares: neededSoftwares)
                    ISM::Core::Notification.softwareList(neededSoftwares: neededSoftwares, installationStatuses: installationStatuses)
                    ISM::Core::Notification.retainedInstallationVersions(statuses: installationStatuses)
                    ISM::Core::Notification.updateQuestion(neededSoftwares.size)

                    userAgreement = Ism.getUserAgreement

                    if userAgreement
                        Ism.startInstallationProcess(neededSoftwares)
                    end
                end

            end

        end
        
    end

end
