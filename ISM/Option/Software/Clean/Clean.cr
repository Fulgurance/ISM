module ISM

    module Option

        class Software

            class Clean < CommandLine::Option

                module Default

                    ShortText = "-c"
                    LongText = "clean"
                    Description = "Review and remove software no longer needed by favourites or their dependencies."
                    Usage = "#{CommandLine::Default::Name} software clean"
                    Examples = Array(String){"#{CommandLine::Default::Name} software clean"}

                end

                def initialize
                    super(  Default::ShortText,
                            Default::LongText,
                            Default::Description,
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
                        ISM::Core::Notification.uninstallationQuestion(unneededSoftwares.size)

                        userAgreement = Ism.getUserAgreement

                        if userAgreement
                            Ism.uninstallSoftwares(unneededSoftwares)
                            ISM::Software::InstallationCheckpoint.cleanObsolete
                        end
                    else
                        ISM::Software::InstallationCheckpoint.cleanObsolete
                        ISM::Core::Notification.noCleaningRequired
                    end
                rescue exception : ArgumentError
                    Ism.cleanCalculationAnimation
                    ISM::Core::Notification.error(message: exception.message.to_s, error: nil)
                    Ism.exitProgram(code: ISM::Core::ExitCode::CleanupFailure)
                end

            end

        end
        
    end

end
