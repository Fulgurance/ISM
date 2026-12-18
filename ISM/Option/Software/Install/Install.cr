module ISM

    module Option

        class Software

            class Install < CommandLine::Option

                module Default

                    ShortText = "-i"
                    LongText = "install"
                    Description = "Install software and dependencies. Add the explicitly requested versions to Default after successful installation."
                    Usage = "#{CommandLine::Default::Name} software install [softwarename] ..."
                    Examples = Array(String){
                        "#{CommandLine::Default::Name} software install Python",
                        "#{CommandLine::Default::Name} software install Python-3.13.0",
                        "#{CommandLine::Default::Name} software install Python Firefox",
                        "#{CommandLine::Default::Name} software install @ProgrammingLanguages-Main:Python"
                    }

                end

                def initialize(shortText = Default::ShortText, longText = Default::LongText, description = Default::Description,
                               usage = Default::Usage, examples = Default::Examples)
                    super(  shortText,
                            longText,
                            description,
                            usage: usage,
                            examples: examples,
                            minimumArguments: 1,
                            multiple: true)
                end

                def start
                    install(temporary: false)
                end

                protected def install(temporary : Bool, withoutCheckpoint : Bool = false)
                    if ARGV.size == 2
                        showHelp
                    else
                        Ism.beginSecurityPlanning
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
                            Ism.exitProgram(code: ISM::Core::ExitCode::SoftwareNotFound)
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
                            Ism.exitProgram(code: ISM::Core::ExitCode::SoftwareVersionUnavailable)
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
                        Ism.approveSecurityPlan(plan: neededSoftwares)
                        installationStatuses = Ism.getInstallationSoftwareStatuses(softwares: neededSoftwares)
                        ISM::Core::Notification.softwareList(neededSoftwares: neededSoftwares, installationStatuses: installationStatuses, temporary: temporary)
                        if temporary
                            ISM::Core::Notification.temporaryInstallation
                        end
                        ISM::Core::Notification.installationQuestion(neededSoftwares.size)

                        userAgreement = Ism.getUserAgreement

                        if userAgreement
                            Ism.startInstallationProcess(neededSoftwares, addFavourites: !temporary, withoutCheckpoint: withoutCheckpoint)
                        end
                    end
                rescue exception : ArgumentError
                    ISM::Core::Notification.error(message: exception.message.to_s, error: nil)
                    Ism.exitProgram(code: ISM::Core::ExitCode::InstallationFailure)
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
