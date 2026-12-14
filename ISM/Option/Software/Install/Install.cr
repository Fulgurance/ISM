module ISM

    module Option

        class Software

            class Install < CommandLine::Option

                module Default

                    ShortText = "-i"
                    LongText = "install"
                    Description = "Install the specified software"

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
                        userRequest = ARGV[2..-1].uniq
                        Ism.requestedSoftwares = Ism.getRequestedSoftwares(userRequest, allowSearchByNameOnly: true)

                        #No match found
                        if userRequest.size != Ism.requestedSoftwares.size
                            wrongArguments = Array(String).new

                            userRequest.each do |request|
                                exist = false

                                Ism.requestedSoftwares.each do |software|
                                    if request.downcase == software.fullName.downcase || request.downcase == software.fullVersionName.downcase
                                        exist = true
                                        break
                                    end
                                end

                                if !exist
                                    wrongArguments.push(request)
                                end
                            end

                            ISM::Core::Notification.noMatchFound(wrongArguments)
                            Ism.exitProgram
                        end

                        #No available version found
                        if Ism.requestedSoftwares.any? {|software| software.version == ""}
                            wrongArguments = Array(String).new

                            Ism.requestedSoftwares.each do |software|
                                if software.version == ""
                                    wrongArguments.push(software.versionName)
                                end
                            end

                            ISM::Core::Notification.noVersionAvailable(wrongArguments)
                            Ism.exitProgram
                        end

                        Ism.requestedSoftwares = confirmReinstallations(softwares: Ism.requestedSoftwares)
                        if Ism.requestedSoftwares.empty?
                            return
                        end


                        Ism.planVersionChanges(automatic: false)
                        neededSoftwares = Ism.getNeededSoftwares

                        Ism.cleanCalculationAnimation
                        ISM::Core::Notification.calculationDone
                        Ism.validateVersionChanges(plan: neededSoftwares)
                        installationStatuses = Ism.getInstallationSoftwareStatuses(softwares: neededSoftwares)
                        ISM::Core::Notification.softwareList(neededSoftwares: neededSoftwares, installationStatuses: installationStatuses)
                        ISM::Core::Notification.installationQuestion(neededSoftwares.size)

                        userAgreement = Ism.getUserAgreement

                        if userAgreement
                            Ism.startInstallationProcess(neededSoftwares)
                        end
                    end
                rescue exception : ArgumentError
                    ISM::Core::Notification.error(message: exception.message.to_s, error: nil)
                    Ism.exitProgram(code: 1)
                end

                # Skips an identical installed selection unless the user explicitly confirms reinstalling it.
                private def confirmReinstallations(softwares : Array(ISM::Software::Information)) : Array(ISM::Software::Information)
                    return softwares.select do |software|
                        if Ism.sameInstalledSoftwareSelection?(software: software)
                            ISM::Core::Notification.reinstallQuestion(software: software)
                            Ism.getUserAgreement
                        else
                            true
                        end
                    end
                end

            end

        end

    end

end
