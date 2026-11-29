module ISM

    module Option

        class Software

            class Update < CommandLine::Option

                module Default

                    ShortText = "-u"
                    LongText = "update"
                    Description = "Performs a software update"
                    UpdateTitle = "Checking avaible updates: "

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

                    ISM::Core::Notification.calculationTitle

                    neededSoftwares = Ism.getNeededSoftwares

                    Ism.cleanCalculationAnimation
                    ISM::Core::Notification.calculationDone
                    ISM::Core::Notification.softwareList(neededSoftwares) do |software|
                        Ism.getSoftwareStatus(software: software)
                    end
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
