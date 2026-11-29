module ISM

    module Option

        class Software

            class Clean < CommandLine::Option

                module Default

                    ShortText = "-c"
                    LongText = "clean"
                    Description = "Clean the system by remove unneeded softwares"

                end

                def initialize
                    super(  Default::ShortText,
                            Default::LongText,
                            Default::Description)
                end

                def start
                    ISM::Core::Notification.calculationTitle

                    unneededSoftwares = Ism.getUnneededSoftwares
                    Ism.requestedSoftwares = unneededSoftwares

                    Ism.cleanCalculationAnimation
                    ISM::Core::Notification.calculationDone

                    if unneededSoftwares.size > 0
                        ISM::Core::Notification.softwareList(unneededSoftwares, :uninstallation) do |software|
                            Ism.getSoftwareStatus(software: software)
                        end
                        ISM::Core::Notification.uninstallationQuestion(unneededSoftwares.size)

                        userAgreement = Ism.getUserAgreement

                        if userAgreement
                            Ism.uninstallSoftwares(unneededSoftwares)
                        end
                    else
                        ISM::Core::Notification.noCleaningRequired
                    end
                end

            end

        end
        
    end

end
