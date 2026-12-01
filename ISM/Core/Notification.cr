module ISM

    module Core

        module Notification

            module Default

                RanAsSuperUserText = "#{CommandLine::Default::Name.capitalize} can't be run as root. Operation aborted."
                NotRanAsMemberOfIsmGroupText = "The current user is not in the #{CommandLine::Default::Name} group (id: #{Core::Security::Default::Id.to_s}). Operation aborted."
                ErrorUnknowArgument = "#{CommandLine::Default::Name.capitalize} error: unknow argument "
                ErrorUnknowArgumentHelp1 = "Use "
                ErrorUnknowArgumentHelp2 = "#{CommandLine::Default::Name} --help "
                ErrorUnknowArgumentHelp3 = "to learn how to use #{CommandLine::Default::Name}"
                ProcessNotificationCharacters = "■"
                InternalErrorTitle = "Internal error"
                TaskBuildingProcessErrorText1 = "The #{CommandLine::Default::Name}'s task located at "
                TaskBuildingProcessErrorText2 = " is facing a compilation issue:"
                TaskBuildingErrorNotificationHelp = "This issue can be related to a software installer or #{CommandLine::Default::Name} itself. Please join this log when you report the bug."
                SetupChrootPermissionsText = "Setting default permissions for the target system"
                PrepareChrootProcText = "Mounting /proc in the target system"
                PrepareChrootSysText = "Mounting /sys in the target system"
                PrepareChrootProcDev = "Mounting /dev in the targeted system"
                PrepareChrootRunText = "Mounting /run in the target system"
                PrepareChrootNetworkText = "Copying network details in the target system"
                DownloadText = "Downloading "
                DownloadAdditionsText = "Downloading additions"
                CheckText = "Checking "
                CheckAdditionsText = "Checking additions"
                CheckIntegrityText = "Checking file integrity"
                CheckAuthenticityText = "Checking file authenticity"
                CheckIntegrityFileText = "Checking integrity for"
                CheckAuthenticityFileText = "Checking authenticity for"
                ExtractText = "Extracting "
                ExtractAdditionsText = "Extracting additions"
                PatchText = "Patching "
                LocalPatchText = "Applying local patch added by the user "
                PrepareText =  "Preparing "
                ConfigureText = "Configuring "
                BuildText = "Building "
                PrepareInstallationText = "Preparing installation for "
                StripFilesText = "Stripping files"
                DeployText = "Deploying"
                UpdateSystemCacheText = "Updating system caches"
                InstallText = "Installing "
                RecordNeededKernelOptionsText = "Recording needed kernel options for "
                CleanText = "Cleaning "
                FuturKernelText = "future kernel (not installed yet)"
                UpdateKernelOptionsDatabaseText = "Updating kernel options database for "
                UninstallText = "Uninstalling "
                ErrorDownloadText = "Failed to download from "
                ErrorRunSystemCommandText1 = "Failed to run "
                ErrorRunSystemCommandText2 = " in "
                ErrorRunSystemCommandText3 = " with environment variables "
                ErrorRunSystemCommandText4 = " with the loaded environment file "
                ErrorRunSystemCommandUnknownError = "#{CommandLine::Default::Name.capitalize} encountered an error with the last executed command, but was not able to record it. The reason is unknown."

                AdditionalVersionText = "Additional Version"
                AmbiguousSearchText = "#{CommandLine::Default::Name.capitalize} is unable to find the requested software because there are multiple entry in the database for this name:"
                AmbiguousSearchTitle = "The software name is ambiguous."
                BuildingPhaseText = "Building Phase"
                CalculationDoneText = "Done !"
                CalculationTitle = "#{CommandLine::Default::Name.capitalize} start to calculate dependencies: "
                DoesntExistText = "Some requested software could not be found. Task cancelled."
                InextricableText = "#{CommandLine::Default::Name.capitalize} stopped due to an inextricable problem of dependencies with these softwares:"
                InstallQuestion = "Proceed with software installation ?"
                InstallSummaryText = " software(s) will be installed."
                InstallationDetailsText = "Installation Complete"
                InstalledSizeDetailText = "Total size"
                InstalledText = "is installed"
                MissingSelectedDependenciesText = "#{CommandLine::Default::Name.capitalize} stopped due to missing unique dependencies not selected yet:"
                MissingSelectionText = "One of these mutually exclusive dependencies must be selected:"
                NeededText = "Some requested software is still required. Task cancelled."
                NewDirectoryNumberDetailText = "New directories"
                NewFileNumberDetailText = "New files"
                NewSoftwareNumberDetailText = "New software number"
                NewSymlinkNumberDetailText = "New symbolic links"
                NewText = "New!"
                NoCleaningRequiredMessage = "No cleaning required. Task complete."
                NoMatchFound = "No match found with the database for "
                NoMatchFoundAdvice = "Try synchronizing the port database."
                NoUpdate = "System up to date."
                NoVersionAvailable = "Some requested versions are not available: "
                NoVersionAvailableAdvice = "Try synchronizing the port database."
                NotInstalledText = "Some requested software is not installed. Task cancelled."
                OptionUpdateText = "Option Update"
                RebuildDueOfCodependencyText = "Rebuild due to a codependency"
                RebuildText = "Rebuild"
                SkippedUpdatesText = "#{CommandLine::Default::Name.capitalize} will skip some updates due to missing dependencies:"
                SoftwareNeeded = "This software is still required by the system: "
                SoftwareNotInstalled = "The following software is not installed: "
                TaskCompilationFailedText = "Failed !"
                TaskCompilationText = "Task compilation in process: "
                CalculationDefaultColumns = 80
                CalculationLeftEdgeFrames = 3
                {% if flag?(:powerpc64) || flag?(:ppc64) || flag?(:ppc64le) %}
                    TerminalWindowSizeRequest = 0x40087468_u64
                {% else %}
                    TerminalWindowSizeRequest = 0x5413_u64
                {% end %}
                UnavailableText1 = "#{CommandLine::Default::Name.capitalize} stopped due to some missing dependencies for the requested softwares:"
                UnavailableText2 = " is missing for "
                UnconfiguredSystemComponentText1 = "The system component "
                UnconfiguredSystemComponentText2 = " is not configured yet. Operation aborted. Please set this component first."
                UninstallQuestion = "Proceed with software removal ?"
                UninstallSummaryText = " software(s) will be removed, including unneeded dependencies."
                UninstalledText = "is uninstalled"
                UpdateQuestion = "Proceed with building the selected software ?"
                UpdateSummaryText = " software(s) will be built for the update."
                UpdateText = "Update"

            end

            def self.ranAsSuperUserError
                puts "#{Default::RanAsSuperUserText.colorize(:yellow)}"
            end

            def self.notRanAsMemberOfIsmGroupError
                puts "#{Default::NotRanAsMemberOfIsmGroupText.colorize(:yellow)}"
            end

            def self.unknownArgumentError
                puts "#{Default::ErrorUnknowArgument.colorize(:yellow)}" + "#{ARGV[0].colorize(:white)}"
                puts    "#{Default::ErrorUnknowArgumentHelp1.colorize(:white)}" +
                        "#{Default::ErrorUnknowArgumentHelp2.colorize(:green)}" +
                        "#{Default::ErrorUnknowArgumentHelp3.colorize(:white)}"
            end

            # Prints a process notification with a green marker, or red for a failure.
            # Example: a failed port open sets failed to true.
            def self.runningProcess(message : String, failed : Bool = false)
                markerColour = :green

                if failed
                    markerColour = :red
                end

                puts "#{Default::ProcessNotificationCharacters.colorize(markerColour)} #{message}"
            end

            def self.runningSubProcess(message : String)
                puts "\t#{"|".colorize(:green)} #{message}"
            end

            def self.error(message : String, error)
                puts
                puts "[#{"!".colorize(:red)}] #{message.colorize(Colorize::ColorRGB.new(255,100,100))}"

                if typeof(error) == Exception
                    puts "[#{"!".colorize(:red)}] "
                    puts "#{error.colorize(Colorize::ColorRGB.new(255,100,100))}"
                end
            end

            def self.internalError(error : String, path : String)
                title = "#{Default::InternalErrorTitle.colorize(:red)}"
                errorText = "#{Default::TaskBuildingProcessErrorText1}#{path}#{Default::TaskBuildingProcessErrorText2}".colorize(Colorize::ColorRGB.new(255,100,100))
                errorMessage = "#{error}".colorize(Colorize::ColorRGB.new(255,100,100))
                help = "\n#{Default::TaskBuildingErrorNotificationHelp.colorize(:red)}"

                errorReport = <<-REPORT
                [ #{title} ]

                #{errorText}

                #{errorMessage}

                #{help}
                REPORT

                puts "\n#{errorReport}\n"
            end

            def self.informationsTitle(name : String, version : String)
                limit = name.size+version.size+2
                text = "#{name.colorize(:green)} /#{version.colorize(Colorize::ColorRGB.new(255,100,100))}/"

                separatorText = String.new

                (0..limit).each do |index|
                    separatorText += "-"
                end

                separatorText = "#{separatorText.colorize(:green)}"

                puts
                puts separatorText
                puts text
                puts separatorText
            end

            def self.information(message : String)
                puts "[#{"Info".colorize(:green)}] #{message}"
            end

            def self.informationCode(message : String)
                puts "#{message.colorize(:magenta).back(Colorize::ColorRGB.new(80, 80, 80))}"
            end

            def self.download(softwareInformation : Software::Information)
                runningProcess(Default::DownloadText+"#{softwareInformation.name.colorize(:green)}")
            end

            def self.downloadAdditions
                runningProcess(Default::DownloadAdditionsText)
            end

            def self.setupChrootPermissions
                runningSubProcess(Default::SetupChrootPermissionsText)
            end

            def self.prepareChrootProc
                runningSubProcess(Default::PrepareChrootProcText)
            end

            def self.prepareChrootSys
                runningSubProcess(Default::PrepareChrootSysText)
            end

            def self.prepareChrootDev
                runningSubProcess(Default::PrepareChrootProcDev)
            end

            def self.prepareChrootRun
                runningSubProcess(Default::PrepareChrootRunText)
            end

            def self.prepareChrootNetwork
                runningSubProcess(Default::PrepareChrootNetworkText)
            end

            def self.check(softwareInformation : Software::Information)
                runningProcess(Default::CheckText+"#{softwareInformation.name.colorize(:green)}")
            end

            def self.checkIntegrity
                runningSubProcess("#{Default::CheckIntegrityText.colorize(:green)}")
            end

            def self.checkAuthenticity
                runningSubProcess("#{Default::CheckAuthenticityText.colorize(:green)}")
            end

            def self.checkIntegrityFile(file : String)
                runningSubProcess(Default::CheckIntegrityFileText+" #{file.colorize(:green)}")
            end

            def self.checkAuthenticityFile(file : String)
                runningSubProcess(Default::CheckAuthenticityFileText+" #{file.colorize(:green)}")
            end

            def self.extract(softwareInformation : Software::Information)
                runningProcess(Default::ExtractText+"#{softwareInformation.name.colorize(:green)}")
            end

            def self.extractAdditions
                runningProcess(Default::ExtractAdditionsText)
            end

            def self.patch(softwareInformation : Software::Information)
                runningProcess(Default::PatchText+"#{softwareInformation.name.colorize(:green)}")
            end

            def self.localPatch(patchName : String)
                runningSubProcess(Default::LocalPatchText+"#{patchName.colorize(:yellow)}")
            end

            def self.prepare(softwareInformation : Software::Information)
                runningProcess(Default::PrepareText+"#{softwareInformation.name.colorize(:green)}")
            end

            def self.configure(softwareInformation : Software::Information)
                runningProcess(Default::ConfigureText+"#{softwareInformation.name.colorize(:green)}")
            end

            def self.build(softwareInformation : Software::Information)
                runningProcess(Default::BuildText+"#{softwareInformation.name.colorize(:green)}")
            end

            def self.prepareInstallation(softwareInformation : Software::Information)
                runningProcess(Default::PrepareInstallationText+"#{softwareInformation.name.colorize(:green)}")
            end

            def self.stripFiles
                runningSubProcess(Default::StripFilesText)
            end

            def self.deploy
                runningSubProcess(Default::DeployText)
            end

            def self.updateSystemCache
                runningSubProcess(Default::UpdateSystemCacheText)
            end

            def self.install(softwareInformation : Software::Information)
                runningProcess(Default::InstallText+"#{softwareInformation.name.colorize(:green)}")
            end

            def self.updateKernelOptionsDatabase(softwareInformation : Software::Information)
                runningProcess(Default::UpdateKernelOptionsDatabaseText+"#{softwareInformation.name.colorize(:green)}")
            end

            def self.recordNeededKernelOptions
                kernelName = (Ism.selectedKernel.name == "" ? Default::FuturKernelText : Ism.selectedKernel.name )

                runningProcess(Default::RecordNeededKernelOptionsText+"#{kernelName.colorize(:green)}")
            end

            def self.clean(softwareInformation : Software::Information)
                runningProcess(Default::CleanText+"#{softwareInformation.name.colorize(:green)}")
            end

            def self.uninstall(softwareInformation : Software::Information)
                runningProcess(Default::UninstallText+"#{softwareInformation.name.colorize(:green)}")
            end

            def self.downloadError(link : String, error = nil)
                error(Default::ErrorDownloadText+link, error)
            end

            def self.runSystemCommandError(arguments : String, path = String.new, environment = Hash(String, String).new, environmentFilePath = String.new, error = nil)

                argumentText = "#{Default::ErrorRunSystemCommandText1}#{arguments.squeeze(" ")}"
                pathText = String.new
                environmentText = String.new
                environmentFilePathText = String.new

                if !path.empty?
                    pathText = "#{Default::ErrorRunSystemCommandText2}#{(Ism.targetSystemInformation.handleChroot ? Ism.settings.rootPath : "")}#{path}".squeeze("/")
                end

                if !environment.empty?
                    environmentText = "#{Default::ErrorRunSystemCommandText3}#{(environment.map { |key| key.join("=") }).join(" ")}"
                end

                if !environmentFilePath.empty?
                    environmentFilePathText = "#{Default::ErrorRunSystemCommandText4}#{environmentFilePath}"
                end

                error( "#{argumentText}#{pathText}#{environmentText}#{environmentFilePathText}",
                                            error)
            end

            def self.noMatchFound(wrongArguments : Array(String))
                puts Default::NoMatchFound + "#{wrongArguments.join(", ").colorize(:green)}"
                puts Default::NoMatchFoundAdvice
                puts
                puts "#{Default::DoesntExistText.colorize(:green)}"
            end

            def self.softwareNotInstalled(wrongArguments : Array(String))
                puts Default::SoftwareNotInstalled + "#{wrongArguments.join(", ").colorize(:green)}"
                puts
                puts "#{Default::NotInstalledText.colorize(:green)}"
            end

            def self.noVersionAvailable(wrongArguments : Array(String))
                puts Default::NoVersionAvailable + "#{wrongArguments.join(", ").colorize(:green)}"
                puts Default::NoVersionAvailableAdvice
                puts
                puts "#{Default::DoesntExistText.colorize(:green)}"
            end

            def self.noUpdatesAvailable
                puts "#{Default::NoUpdate.colorize(:green)}"
            end

            def self.noCleaningRequired
                puts "#{Default::NoCleaningRequiredMessage.colorize(:green)}"
            end

            def self.softwareStillRequired(wrongArguments : Array(String))
                puts Default::SoftwareNeeded + "#{wrongArguments.join(", ").colorize(:green)}"
                puts
                puts "#{Default::NeededText.colorize(:green)}"
            end

            def self.skippedUpdates
                puts "#{Default::SkippedUpdatesText.colorize(:yellow)}"
                puts
            end

            def self.ambiguousSearch(matches : Array(String))
                names = String.new

                puts
                puts "#{Default::AmbiguousSearchTitle.colorize(:yellow)}"
                puts "\n"

                matches.each_with_index do |name, index|
                    names += "#{name.colorize(:red)}#{index < matches.size-1 ? ", " : "."}"
                end

                puts "#{Default::AmbiguousSearchText.colorize(:green)} #{names}"
            end

            def self.unconfiguredSystemComponent(component : Software::Information)
                componentText = "#{("@"+component.port).colorize(:red)}:#{component.name.colorize(:green)}"

                puts
                puts "#{Default::UnconfiguredSystemComponentText1.colorize(:yellow)}#{componentText}#{Default::UnconfiguredSystemComponentText2.colorize(:yellow)}"
            end

            def self.unavailableDependency(software : Software::Information, dependency : Software::Information, allowTitle = true)
                puts

                if allowTitle
                    puts "#{Default::UnavailableText1.colorize(:yellow)}"
                    puts "\n"
                end

                dependencyText = "#{dependency.fullName.colorize(:magenta)}" + " /" + "#{dependency.version.colorize(Colorize::ColorRGB.new(255,100,100))}" + "/ "

                optionsText = "{ "

                if dependency.options.empty?
                    optionsText += "#{"#{CommandLine::Default::NoOptionText} ".colorize(:dark_gray)}"
                end

                dependency.options.each do |option|
                    if option.active
                        optionsText += "#{option.name.colorize(:red)}"
                    else
                        optionsText += "#{option.name.colorize(:blue)}"
                    end
                    optionsText += " "
                end
                optionsText += "}"

                missingDependencyText = "#{Default::UnavailableText2.colorize(:red)}"

                softwareText = "#{software.fullName.colorize(:green)}" + " /" + "#{software.version.colorize(Colorize::ColorRGB.new(255,100,100))}" + "/"

                puts "\t" + dependencyText + optionsText + missingDependencyText + softwareText + "\n"

                if allowTitle
                    puts "\n"
                end
            end

            def self.inextricableDependencies(treeArrays : Array(Array(Software::Information)))
                dependencyChains = Array(Array(Software::Information)).new

                    #TO DO ?
                    dependencyChains = treeArrays

                    puts
                    puts "#{Default::InextricableText.colorize(:yellow)}"
                    puts "\n"

                    #Now we print each chains with in highlight the first and last one
                    dependencyChains.each do |chain|

                        chain.each_with_index do |software, index|
                            if index == 0
                                color = :green
                            else
                                color = :magenta
                            end

                            softwareText = "#{software.fullName.colorize(color)} /#{software.version.colorize(Colorize::ColorRGB.new(255,100,100))}/ "
                            optionsText = "{ "

                            if software.options.empty?
                                optionsText += "#{"#{CommandLine::Default::NoOptionText} ".colorize(:dark_gray)}"
                            end

                            software.options.each do |option|
                                if option.active
                                    optionsText += "#{option.name.colorize(:red)}"
                                else
                                    optionsText += "#{option.name.colorize(:blue)}"
                                end
                                optionsText += " "
                            end
                            optionsText += "}"

                            puts "\t#{softwareText} #{optionsText}\n"
                        end

                        puts "\n"

                    end

                    puts "\n"
            end

            def self.missingSelectedDependencies(fullName : String, version : String, dependencySelection : Array(Array(String)))
                puts "#{Default::MissingSelectedDependenciesText.colorize(:yellow)}"
                puts "\n"

                puts "#{fullName.colorize(:magenta)}" + " /" + "#{version.colorize(Colorize::ColorRGB.new(255,100,100))}" + "/ "

                dependencySelection.each do |selection|
                    dependencySet = selection.map { |entry| "#{(entry[0..entry.index(":")])[0..-2].colorize(:red)}:#{entry.gsub(entry[0..entry.index(":")],"").colorize(:green)}" }

                    puts "\t#{Default::MissingSelectionText.colorize(:magenta)} #{dependencySet.join(" | ")}"
                end

                puts "\n"
            end

            # Prints software and options, with installation statuses when supplied.
            # Example: an installation status of :new adds the existing New label.
            def self.softwareList(neededSoftwares : Array(Software::Information), installationStatuses : Array(Symbol)? = nil)
                puts "\n"

                index = 0

                while index < neededSoftwares.size
                    software = neededSoftwares[index]
                    softwareText = "#{"@#{software.port}".colorize(:red)}:#{software.name.colorize(:green)} /#{software.version.colorize(Colorize::ColorRGB.new(255,100,100))}/"
                    optionsText = "{ "

                    if software.options.empty?
                        optionsText += "#{"#{CommandLine::Default::NoOptionText} ".colorize(:dark_gray)}"
                    end

                    optionIndex = 0

                    while optionIndex < software.options.size
                        option = software.options[optionIndex]

                        if option.active
                            optionsText += "#{option.name.colorize(:red)}"
                        else
                            optionsText += "#{option.name.colorize(:blue)}"
                        end

                        optionsText += " "
                        optionIndex += 1
                    end

                    optionsText += "}"

                    additionalText = ""

                    if installationStatuses
                        additionalText += "(#{(software.type+":").colorize(:light_magenta)} "

                        additionalText += installationSoftwareStatusText(software: software, status: installationStatuses[index])
                        additionalText += ")"
                    end

                    puts "\t" + softwareText + " " + optionsText + " " + additionalText + "\n"
                    index += 1
                end

                puts "\n"
            end

            # Formats the installation status for a software list entry.
            # Example: :buildingPhase includes the enabled pass number.
            private def self.installationSoftwareStatusText(software : Software::Information, status : Symbol) : String
                case status
                when :codependency
                    "#{Default::RebuildDueOfCodependencyText.colorize(:yellow)}"
                when :new
                    "#{Default::NewText.colorize(:yellow)}"
                when :additionalVersion
                    "#{Default::AdditionalVersionText.colorize(:yellow)}"
                when :update
                    "#{Default::UpdateText.colorize(:yellow)}"
                when :buildingPhase
                    "#{Default::BuildingPhaseText.colorize(:yellow)} #{software.getEnabledPassNumber.colorize(:yellow)}"
                when :optionUpdate
                    "#{Default::OptionUpdateText.colorize(:yellow)}"
                when :rebuild
                    "#{Default::RebuildText.colorize(:yellow)}"
                else
                    ""
                end
            end

            def self.installationQuestion(softwareNumber : Int32)
                summaryText = softwareNumber.to_s + Default::InstallSummaryText + "\n"

                puts "#{summaryText.colorize(:green)}"

                print   "#{Default::InstallQuestion}" +
                        "[" + "#{CommandLine::Default::YesReplyOption.colorize(:green)}" +
                        "/" + "#{CommandLine::Default::NoReplyOption.colorize(:red)}" + "]"
            end

            def self.uninstallationQuestion(softwareNumber : Int32)
                summaryText = softwareNumber.to_s + Default::UninstallSummaryText + "\n"

                puts "#{summaryText.colorize(:green)}"

                print   "#{Default::UninstallQuestion.colorize}" +
                        "[" + "#{CommandLine::Default::YesReplyOption.colorize(:green)}" +
                        "/" + "#{CommandLine::Default::NoReplyOption.colorize(:red)}" + "]"
            end

            def self.updateQuestion(softwareNumber : Int32)
                summaryText = softwareNumber.to_s + Default::UpdateSummaryText + "\n"

                puts "#{summaryText.colorize(:green)}"

                print   "#{Default::UpdateQuestion.colorize.mode(:underline)}" +
                        "[" + "#{CommandLine::Default::YesReplyOption.colorize(:green)}" +
                        "/" + "#{CommandLine::Default::NoReplyOption.colorize(:red)}" + "]"
            end

            def self.softwareInstallationStarted(index : Int32, limit : Int32, port : String, name : String, version : String, passNumber = 0)
                puts    "#{"<<".colorize(:light_magenta)}" +
                        " ["+"#{(index+1).to_s.colorize(Colorize::ColorRGB.new(255,170,0))}" +
                        " / #{limit.to_s.colorize(:light_red)}" +
                        "] #{CommandLine::Default::InstallingText} " +
                        "#{"@#{port}".colorize(:red)}:#{name.colorize(:green)}#{passNumber == 0 ? "" : " (Pass#{passNumber})".colorize(:yellow)} /#{version.colorize(Colorize::ColorRGB.new(255,100,100))}/" +
                        "\n\n"
            end

            def self.softwareInstallationCompleted(index : Int32, limit : Int32, port : String, name : String, version : String, passNumber = 0)
                puts
                puts    "#{"@#{port}".colorize(:red)}:#{name.colorize(:green)}#{passNumber == 0 ? "" : " (Pass#{passNumber})".colorize(:yellow)} /#{version.colorize(Colorize::ColorRGB.new(255,100,100))}/" +
                        " #{Default::InstalledText} " +
                        "["+"#{(index+1).to_s.colorize(Colorize::ColorRGB.new(255,170,0))}" +
                        " / "+"#{limit.to_s.colorize(:light_red)}"+"] " +
                        "#{">>".colorize(:light_magenta)}" +
                        "\n"
            end

            def self.softwareUninstallationStarted(index : Int32, limit : Int32, port : String, name : String, version : String)
                puts    "\n#{"<<".colorize(:light_magenta)}" +
                        " ["+"#{(index+1).to_s.colorize(Colorize::ColorRGB.new(255,170,0))}" +
                        " / #{limit.to_s.colorize(:light_red)}" +
                        "] #{CommandLine::Default::UninstallingText} " +
                        "#{"@#{port}".colorize(:red)}:#{name.colorize(:green)} /#{version.colorize(Colorize::ColorRGB.new(255,100,100))}/" +
                        "\n\n"
            end

            def self.softwareUninstallationCompleted(index : Int32, limit : Int32, port : String, name : String, version : String)
                puts
                puts    "#{"@#{port}".colorize(:red)}:#{name.colorize(:green)} /#{version.colorize(Colorize::ColorRGB.new(255,100,100))}/" +
                        " #{Default::UninstalledText} " +
                        "["+"#{(index+1).to_s.colorize(Colorize::ColorRGB.new(255,170,0))}" +
                        " / "+"#{limit.to_s.colorize(:light_red)}"+"] " +
                        "#{">>".colorize(:light_magenta)}" +
                        "\n"
            end

            def self.installationDetails(softwareNumber : UInt32, directoryNumber : UInt128,
                                             symlinkNumber : UInt128, fileNumber : UInt128, totalSize : UInt128)
                title = Default::InstallationDetailsText

                puts    "\n[ #{title.colorize(:green)} ]\n\n" +
                        "#{Default::NewSoftwareNumberDetailText.colorize(:green)}: #{softwareNumber.colorize(Colorize::ColorRGB.new(255,100,100))}\n" +
                        "#{Default::NewDirectoryNumberDetailText.colorize(:green)}: #{directoryNumber.colorize(Colorize::ColorRGB.new(255,100,100))}\n" +
                        "#{Default::NewSymlinkNumberDetailText.colorize(:green)}: #{symlinkNumber.colorize(Colorize::ColorRGB.new(255,100,100))}\n" +
                        "#{Default::NewFileNumberDetailText.colorize(:green)}: #{fileNumber.colorize(Colorize::ColorRGB.new(255,100,100))}\n" +
                        "#{Default::InstalledSizeDetailText.colorize(:green)}: #{totalSize.humanize_bytes.colorize(Colorize::ColorRGB.new(255,100,100))}\n\n"
            end

            # Prints the key identity in the software search layout.
            # Example: list prefixes the author, email and URL with an entry number.
            def self.keyringPublicKey(entry : JSON::Any, number : Int32? = nil)
                if number
                    puts "[#{number.colorize(:green)}]"
                end

                puts "Author: #{entry["author"].to_json[1...-1].colorize(:green)}"
                puts "Email: #{entry["email"].to_json[1...-1].colorize(:green)}"
                puts "URL: #{entry["url"].to_json[1...-1].colorize(:green)}"
            end

            # Displays a port key before asking the user to add it to the keyring.
            # Example: the prompt accepts the existing yes and no replies.
            def self.acceptPortPublicKeyQuestion(portName : String, entry : JSON::Any)
                puts
                portText = "@#{portName}".colorize(Colorize::ColorRGB.new(255,100,100))
                puts "New public key for #{portText}"
                keyringPublicKey(entry: entry)
                print "Accept this public key? [#{CommandLine::Default::YesReplyOption.colorize(:green)}/#{CommandLine::Default::NoReplyOption.colorize(:red)}] "
                STDOUT.flush
            end

            def self.separator
                puts "\n"
                puts "#{CommandLine::Default::Separator.colorize(:green)}\n"
                puts "\n"
            end

            def self.calculationTitle
                Ism.startCalculationAnimation(title: Default::CalculationTitle)
            end

            def self.calculationDone
                print "#{Default::CalculationDoneText.colorize(:green)}\n"
            end

            # Draws a compiler frame using the same renderer as dependency and port calculations.
            # Example: Crystal progress shortens when the output terminal narrows.
            def self.taskCompilationProgress(frame : Int32)
                calculationProgress(title: Default::TaskCompilationText, text: CommandLine::Default::CompilationWaitingText, frame: frame)
            end

            # Redraws the whole animation to fit the available terminal columns.
            # Example: a narrow terminal shows shortened waiting text without the heading.
            def self.calculationProgress(title : String, text : String, frame : Int32)
                if !STDOUT.tty?
                    return
                end

                width = calculationWidth
                prefix = calculationPrefix(title: title, width: width, minimumTextWidth: 12)
                text = fitCalculationText(text: text, width: width - prefix.size)

                if text.empty?
                    STDOUT.print("\r\e[2K#{prefix}")
                    STDOUT.flush
                    return
                end

                frameText, highlightedIndex = calculationSweep(text: text, frame: frame)
                cursorColumn = prefix.size + highlightedIndex + 1
                STDOUT.print("\r\e[2K#{prefix}#{frameText}\e[#{cursorColumn}G")
                STDOUT.flush
            end

            # Returns the frame text and the zero-based index of its highlighted character.
            # Example: the cursor can follow the first character when the sweep returns left.
            private def self.calculationSweep(text : String, frame : Int32) : Tuple(String, Int32)
                length = text.size
                colour = calculationColour(frame: frame + 1)

                if length == 1
                    return {text.colorize(colour).to_s, 0}
                end

                last = length - 1
                hold = Default::CalculationLeftEdgeFrames
                cycle = last * 2 + hold - 1
                step = frame % cycle

                if step < hold
                    if frame < hold
                        return {"#{text[0].colorize(colour)}#{text[1..].colorize(:dark_gray)}", 0}
                    end

                    return {"#{text[0].colorize(colour)}#{" " * last}", 0}
                end

                distance = step - hold + 1

                if distance <= last
                    return {"#{" " * distance}#{text[distance].colorize(colour)}#{text[(distance + 1)..].colorize(:dark_gray)}", distance}
                end

                position = cycle - step
                return {"#{text[0, position].colorize(:dark_gray)}#{text[position].colorize(colour)}#{" " * (last - position)}", position}
            end

            # Removes the current animation and leaves room for the caller's final status.
            # Example: Done ! fits beside the heading only if the terminal is wide enough.
            def self.clearCalculationProgress(title : String)
                width = calculationWidth
                prefix = calculationPrefix(title: title, width: width, minimumTextWidth: Default::CalculationDoneText.size)
                STDOUT.print("\r\e[2K#{prefix}")
                STDOUT.flush
            end

            # Cycles the highlight through red, blue and green as the calculation animation does.
            # Example: the first 20 frames brighten the red channel.
            private def self.calculationColour(frame : Int32) : Colorize::ColorRGB
                phase = frame % 120
                step = phase % 60
                red = step.clamp(0, 20) * 10
                blue = (step - 20).clamp(0, 20) * 10
                green = (step - 40).clamp(0, 20) * 10

                if phase >= 60
                    return Colorize::ColorRGB.new((255 - red).to_u8, (255 - green).to_u8, (255 - blue).to_u8)
                end

                return Colorize::ColorRGB.new((55 + red).to_u8, (55 + green).to_u8, (55 + blue).to_u8)
            end

            # Replaces the progress line with the compilation result.
            # Example: redirected output receives one plain status line.
            def self.taskCompilationResult(success : Bool)
                text = success ? Default::CalculationDoneText : Default::TaskCompilationFailedText

                if !STDOUT.tty?
                    STDOUT.puts "#{Default::TaskCompilationText}#{text}"
                    STDOUT.flush
                    return
                end

                width = calculationWidth
                prefix = calculationPrefix(title: Default::TaskCompilationText, width: width, minimumTextWidth: text.size)
                text = fitCalculationText(text: text, width: width - prefix.size)

                if success
                    STDOUT.puts "\r\e[2K#{prefix}#{text.colorize(:green)}"
                else
                    STDOUT.puts "\r\e[2K#{prefix}#{text.colorize(Colorize::ColorRGB.new(255,100,100))}"
                end

                STDOUT.flush
            end

            # Reads the current output terminal width without spawning a process.
            # Example: an 18-column terminal leaves 17 columns available for text.
            private def self.calculationWidth : Int32
                dimensions = LibC::TerminalWindowSize.new
                result = LibC.terminal_ioctl(STDOUT.fd, LibC::ULong.new(Default::TerminalWindowSizeRequest), pointerof(dimensions))

                if result == 0 && dimensions.columns > 0
                    return Math.max(dimensions.columns.to_i - 1, 1)
                end

                return Default::CalculationDefaultColumns - 1
            end

            # Keeps a heading when it fits beside the waiting text or final status.
            # Example: a narrow terminal displays the waiting text by itself.
            private def self.calculationPrefix(title : String, width : Int32, minimumTextWidth : Int32) : String
                if width >= title.size + minimumTextWidth
                    return title
                end

                return ""
            end

            # Fits the ASCII status text to the space available before adding colour.
            # Example: a 12-character limit displays a shortened waiting message.
            private def self.fitCalculationText(text : String, width : Int32) : String
                if text.size <= width
                    return text
                end

                if width <= 3
                    return text[0, width]
                end

                return text[0, width - 3] + "..."
            end

            def self.taskBuildError(error : String, path : String)
                internalError(error: error, path: path)
            end

            # Prints the reason why an install plan was rejected.
            # Example: the plan requests two mutually exclusive providers.
            def self.packageChoiceConflict(conflict : String)
                STDERR.puts "Package dependency conflict: #{conflict}"
            end

            # Prints compiler diagnostics from a successful task build.
            # Example: a warning stays visible even though installation continues.
            def self.compilerDiagnostics(diagnostics : String)
                STDERR.print(diagnostics)
            end

        end

    end

end
