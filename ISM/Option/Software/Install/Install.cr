module ISM

    module Option

        class Software

            class Install < CommandLine::Option

                module Default

                    RebuildFailure = "Cannot rebuild %s"
                    Absent = "%s is not installed on this system."
                    InstallAction = "ism software install %s"
                    ShortText = "-i"
                    LongText = "install"
                    Description = "Install software and retain explicit requests in the plan."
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

                def showHelp
                    super
                    unless longText == Default::LongText
                        return
                    end
                    puts "  Related commands".colorize(Core::Colour::Default::Green)
                    columns = Core::Display.widths(24, 36)
                    colours = {Core::Colour::Default::White, Core::Colour::Default::DarkGray}
                    Core::Display.row(columns, {"installtemporary", "Keep explicit requests unchanged"}, colours)
                    Core::Display.row(columns, {"installwithoutcheckpoint", "Start a clean build"}, colours)
                    puts
                rescue ismFailure
                    ISM::Error.propagate(ismFailure)
                end

                def start
                    install(temporary: false)
                rescue ismFailure
                    ISM::Error.propagate(ismFailure)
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

                        rebuild = self.is_a?(ISM::Option::Software::Rebuild)

                        if rebuild
                            targets = userRequest.map do |request|
                                begin
                                    Ism.installedTargets([request]).first
                                rescue missing : ArgumentError
                                    unless missing.message == CommandLine::Default::InstalledRemovalNoMatch % request.inspect
                                        raise missing
                                    end
                                    Core::Interface.problem(Install::Default::RebuildFailure % request, Install::Default::Absent % request, Install::Default::InstallAction % request)
                                    Ism.exitProgram(code: Core::ExitCode::InstallationFailure)
                                end
                            end
                            Ism.requestedSoftwares = targets.map { |s| Ism.getSoftwareInformation(s.fullVersionName) }
                        else
                            Ism.requestedSoftwares = confirmReinstallations(softwares: Ism.requestedSoftwares)
                        end
                        if Ism.requestedSoftwares.empty?
                            return
                        end


                        Ism.planVersionChanges(automatic: false)
                        neededSoftwares = Ism.getNeededSoftwares

                        Ism.cleanCalculationAnimation
                        ISM::Core::Notification.calculationDone
                        Ism.checkStructuralChanges(neededSoftwares)
                        Ism.validateVersionChanges(plan: neededSoftwares)
                        Ism.verifyTaskCleanup(neededSoftwares)
                        Ism.approveSecurityPlan(plan: neededSoftwares)
                        installationStatuses = Ism.getInstallationSoftwareStatuses(softwares: neededSoftwares)
                        ISM::Core::Notification.softwareList(neededSoftwares: neededSoftwares, installationStatuses: installationStatuses, temporary: temporary)
                        if temporary
                            ISM::Core::Notification.temporaryInstallation
                        end
                        Ism.analyseInstallers(plan: neededSoftwares)
                        ISM::Core::Notification.planQuestion(installationStatuses, ISM::Core::Notification::Default::InstallQuestion)

                        userAgreement = Ism.getUserAgreement

                        if userAgreement
                            Ism.startInstallationProcess(neededSoftwares, addFavourites: !temporary && !rebuild, withoutCheckpoint: withoutCheckpoint)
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
                rescue ismFailure
                    ISM::Error.propagate(ismFailure)
                end

            end

        end

    end

end
