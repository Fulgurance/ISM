module ISM

    module Core

        module Notification

            module Default

                OperationBusyText = "ISM is busy"
                OperationBusyReason = "Another #{CommandLine::Default::Name} instance is using shared files."
                OperationBusyResourceReason = "Another #{CommandLine::Default::Name} instance is using %s."
                OperationBusyResources = {
                    "Settings" => "the settings",
                    "Catalogue" => "the port and software catalogue",
                    "Installed" => "the installed software records",
                    "Kernel" => "the kernel sources or configuration",
                    "Keyring" => "the keyring",
                    "Version" => "the installed #{CommandLine::Default::Name} version"
                }
                OperationBusyAdvice = "No changes were made. Try again after the other command finishes."
                ReasonLabel = "Reason:"

                UsingKernelReplacements = "Using recorded kernel symbol replacements"
                CheckingKernel = "Checking installed kernel requirements"
                CheckingLibraries = "Checking installed shared libraries"
                KernelExploreQuestion = "Explore solutions?"
                KernelImageQuestion = "Rebuild the missing kernel image using the installed configuration?"
                KernelSourceQuestion = "Use the configuration in the kernel sources to rebuild the kernel?"
                KernelDefaultsQuestion = "Generate a default configuration with installed software requirements and rebuild the kernel?"
                KernelApplyQuestion = "Use this verified kernel configuration?"
                KernelReplaceQuestion = "Choose a replacement symbol?"
                KernelIntegerValuePrompt = "Type the decimal integer: "
                KernelHexadecimalValuePrompt = "Type the hexadecimal value (0x prefix optional): "
                KernelStringValuePrompt = "Type the string value (Enter for an empty string): "
                KernelOptionEnableChoiceHelpText = "Type 1 for built-in or 2 for a module. Enter selects built-in."
                KernelEditQuestion = "Enable, disable or quit?"
                KernelEditChoices = "e/d/q"
                KernelEnablePrompt = "Symbol to enable (Tab to complete): "
                KernelDisablePrompt = "Symbol to disable (Tab to complete): "
                KernelReplacementPrompt = "Replacement symbol (Tab to complete): "
                KernelReplacementNumberPrompt = "Type the replacement number (Enter to cancel): "
                KernelReplacementNumberFormat = "[%s] %s"
                KernelFailed = "Failed to solve the kernel configuration. Failed!"
                KernelOptionEnabledText = "Enabled %s with value %s."
                KernelOptionDisabledText = "Disabled %s with value %s."
                KernelOptionResultFailureText = "Failed to set %s to %s."
                KernelOptionResultNoValueText = "Failed to set %s."
                KernelConfigurationSaved = "Kernel configuration saved."
                KernelSolved = "Solved!"
                VersionComparison = /(?:[<>]=?|=)\d+\.\d+\.\d+(?:[-+][\w.-]*\w)?(?: ~ [<>]=?\d+\.\d+\.\d+(?:[-+][\w.-]*\w)?)?/
                ForegroundColourReset = "\e[39m"
                KernelSymbolPattern = /\bCONFIG_[A-Za-z0-9_]+\b/
                KernelCompletionLimit = 24
                KernelSymbolInputLimit = 256

                InstallationSoftwareHeading = "Software"
                InstallationVersionHeading = "Version"
                InstallationBuildTimeHeading = "Build time"
                InstallationResultHeading = "Result"
                InstallationInstalledResult = "Installed"
                StartedLabel = "Started               %s"
                FinishedLabel = "Finished              %s"
                TotalElapsedTimeLabel = "Total elapsed time    %s"
                InstalledSizeLabel = "Installed size        %s"
                InstallationFileCountSummary = "Files %s    Directories %s    Symbolic links %s"
                BuildLogsLabel = "Build logs            %s"
                RestartOneProcess = "1 process is using a previous library version"
                RestartSeveralProcesses = "%s processes are using previous library versions"
                RestartProcess = "    [%s] %s (PID %s)"
                RestartLibrary = "        Library: %s"
                RestartAdvice = "Restart the affected processes when it is safe to do so."
                RestartScanIncomplete = "Some processes could not be checked for library updates."
                LibraryProblems = "Installation finished. Shared library issues need attention."
                LibraryWarnings = "Shared libraries to review"
                LibraryFinding = "    %s"
                InstallationSuccessSummary = "All %s software installations succeeded."
                HoursMinutesSecondsFormat = "%s h %s min %s s"
                MinutesSecondsFormat = "%s min %s s"
                SecondsFormat = "%s s"
                KeyAuthorLabel = "Author: %s"
                KeyEmailLabel = "Email: %s"
                KeyUrlLabel = "URL: %s"
                NewPublicKeyForText = "New public key for %s"
                AcceptThisPublicKeyText = "Accept this public key? [%s/%s] "

                RanAsSuperUserText = "#{CommandLine::Default::Name.capitalize} can't be run as root. Operation aborted."
                NotRanAsMemberOfIsmGroupText = "The current user is not in the #{CommandLine::Default::Name} group (id: #{Core::Security::Default::Id.to_s}). Operation aborted."
                ProcessNotificationCharacters = Terminal::Default::Marker
                RestoreInstalledSecurityMapsText = "Establishing file ownership and permissions based on security maps"
                FinishInstalledSecurityMapsText = "Adjusting file ownership and permissions based on security maps"
                SetupChrootPermissionsText = "Setting baseline ownership for the target system"
                MountTargetText = "Mounting %s in the target system"
                PrepareChrootNetworkText = "Copying network details in the target system"
                DownloadText = "Downloading "
                DownloadAdditionText = "Downloading addition %s"
                CheckText = "Checking "
                    CheckIntegrityText = "Checking file integrity"
                CheckAuthenticityText = "Checking file authenticity"
                CheckIntegrityFileText = "Checking integrity for"
                CheckAuthenticityFileText = "Checking authenticity for"
                ExtractText = "Extracting "
                ExtractAdditionsText = "Extracting additions"
                PatchText = "Patching "
                LocalPatchText = "Applying local patch "
                ApplyingPatchText = "Applying patch "
                PrepareText =  "Preparing "
                ConfigureText = "Configuring "
                BuildText = "Building "
                PrepareInstallationText = "Preparing installation for "
                ApplySecurityMapText = "Applying security map"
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

                TemporaryLabel = " (Temporary)"
                TemporaryNotice = "Explicit requests remain unchanged. Plan cleanup may remove unneeded software."
                AdditionalVersionText = "Additional Version"
                DowngradeText = "Downgrade"
                UpgradeText = "Upgrade"
                ReplaceVersionText = "%s from %s"
                VersionChoiceTitle = "Installing %s"
                VersionChoiceQuestion = "How would you like to proceed?"
                ParallelInstallationText = "Install an additional version"
                RemoveCrossToolchainText = "Removing the temporary cross-toolchain"
                AmbiguousSearchText = "#{CommandLine::Default::Name.capitalize} is unable to find the requested software because there are multiple entry in the database for this name:"
                AmbiguousSearchTitle = "The software name is ambiguous."
                BuildingPhaseText = "Building Phase"
                CalculationDoneText = "Done !"
                CalculationTitle = "Dependency resolution: "
                InextricableText = "#{CommandLine::Default::Name.capitalize} stopped due to an inextricable problem of dependencies with these softwares:"
                ReinstallQuestion = "%s is already installed. Reinstall it?"
                InstallQuestion = "Proceed with software installation?"
                SingularSoftwareText = "package"
                PluralSoftwareText = "packages"
                InstallSummaryText = "%s %s will be installed."
                InstallationDetailsText = "Installation Complete"
                InstalledSizeDetailText = "Total size"
                InstalledText = "is installed"
                MissingSelectedDependenciesText = "#{CommandLine::Default::Name.capitalize} stopped due to missing unique dependencies not selected yet:"
                MissingSelectionText = "One of these mutually exclusive dependencies must be selected:"
                NewDirectoryNumberDetailText = "New directories"
                NewFileNumberDetailText = "New files"
                NewSoftwareNumberDetailText = "New software number"
                NewSymlinkNumberDetailText = "New symbolic links"
                NewText = "New!"
                NoCleaningRequiredMessage = "No cleaning required. Task complete."
                NoMatchFound = "No matching package found for "
                NoMatchFoundAdvice = "Try synchronizing the port database."
                NoUpdate = "System up to date."
                NoVersionAvailable = "Some requested versions are not available: "
                NoVersionAvailableAdvice = "Try synchronizing the port database."
                OptionUpdateText = "Option Update"
                RebuildDueOfCodependencyText = "Rebuild due to a codependency"
                RebuildText = "Rebuild"
                SkippedUpdatesText = "#{CommandLine::Default::Name.capitalize} will skip some updates due to missing dependencies:"
                SoftwareNeeded = "This software is still required by the system: "
                SoftwareNotInstalled = "The following software is not installed: "
                TaskCompilationFailedText = "Failed !"
                TaskCompilationText = "Task compilation: "

                CalculationLeftEdgeFrames = 3
                CalculationTextColourReset = Colorize.enabled? ? "\e[0m" : ""
                UnavailableText1 = "#{CommandLine::Default::Name.capitalize} stopped due to some missing dependencies for the requested softwares:"
                UnavailableText2 = " is missing for "
                UnconfiguredSystemComponentText1 = "The system component "
                UnconfiguredSystemComponentText2 = " is not configured yet. Operation aborted. Please set this component first."
                UninstallQuestion = "Proceed with software removal?"

                UninstallRequestedSummaryText = "%s %s will be removed."
                UninstallSummaryText = "%s %s will be removed, including unneeded dependencies."
                UninstalledText = "is uninstalled"
                UpdateQuestion = "Proceed with the software update?"
                UpdateSummaryText = "%s %s will be built for the update."
                UpdateText = "Update"

            end

            def self.ranAsSuperUserError
                error(Default::RanAsSuperUserText, nil, title: "Cannot start ISM")
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            def self.notRanAsMemberOfIsmGroupError
                error(Default::NotRanAsMemberOfIsmGroupText, nil, title: "Access denied")
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            def self.unknownArgumentError(argument : String = ARGV.first?.to_s)
                error("Unknown argument #{argument.inspect}.", nil, title: "Invalid command", action: "Run ism help to see the available commands.")
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            # Reports contention without touching logs, the terminal title or target state.
            def self.operationBusy(resource : ISM::Core::OperationGuard::Default::Resource? = nil)
                reason = Default::OperationBusyReason

                if resource
                    reason = Default::OperationBusyResourceReason % {Default::OperationBusyResources[resource.to_s]}
                end
                error(reason, nil, title: Default::OperationBusyText, action: Default::OperationBusyAdvice)
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            # Colours each Reason label while preserving the surrounding message colour.
            # Example: an error can keep its red body and show its Reason labels in green.
            def self.colourReasonLabels(text : String, textColour : Symbol? = nil) : String
                label = Default::ReasonLabel.colorize(ISM::Core::Colour::Default::Green).to_s

                if textColour
                    parts = Array(String).new

                    text.split(Default::ReasonLabel).each do |part|
                        parts << part.colorize(textColour).to_s
                    end

                    return parts.join(label)
                end

                return text.gsub(Default::ReasonLabel, label)
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            # Prints a process notification with a green marker, or red for a failure.
            # Example: a failed port open sets failed to true.
            def self.runningProcess(message : String, failed : Bool = false)
                if failed
                    marker = Default::ProcessNotificationCharacters.colorize(ISM::Core::Colour::Default::Red)
                    printTaskNotification(message: "#{marker} #{message}")
                else
                    marker = Default::ProcessNotificationCharacters.colorize(ISM::Core::Colour::Default::Green)
                    puts "#{marker} #{message}"
                end
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            def self.runningSubProcess(message : String)
                printTaskNotification(message: "\t#{"|".colorize(ISM::Core::Colour::Default::Green)} #{message}")
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            def self.colourVersionComparisons(text : String, colour : Colour::Value) : String
                unless Default::VersionComparison.matches?(text)
                    return text.colorize(colour).to_s
                end

                String.build do |output|
                    offset = 0

                    text.scan(Default::VersionComparison) do |match|
                        if match.byte_begin > offset
                            output << text.byte_slice(offset, match.byte_begin - offset).colorize(colour)
                        end
                        output << match[0].colorize(Colour::Default::Purple)
                        offset = match.byte_end
                    end
                    if offset < text.bytesize
                        output << text.byte_slice(offset, text.bytesize - offset).colorize(colour)
                    end
                end
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            def self.error(message : String, error, title : String = "ISM error", logPath : String? = nil, action : String? = nil)
                report = String.build do |text|
                    text << "\n" << errorHeading(title, installation: true) << "\n\n"
                    text << Default::ReasonLabel.colorize(Colour::Default::White) << " "
                    text << colourVersionComparisons(message, Colour::Default::ErrorDetails)
                    if error && !error.to_s.empty? && error.to_s != message
                        text << "\n" << error.to_s.colorize(Colour::Default::ErrorDetails)
                    end
                    if action
                        text << "\n" << "Action: ".colorize(Colour::Default::White) << action
                    end
                    if logPath
                        text << "\n\nLog: " << logPath.colorize(Colour::Default::Green)
                    end
                end
                if InstallationOutput.taskToken
                    printTaskNotification(message: report)
                else
                    STDOUT.flush
                    STDERR.puts report
                end
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            # Prints a notification outside the installation pane while command output keeps its own view.
            # Example: the Stripping files notification stays visible above the install output.
            private def self.printTaskNotification(message : String)
                InstallationOutput.signalTaskNotification(event: "notification")
                puts message
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            ensure
                InstallationOutput.signalTaskNotification(event: "end-notification")
            end

            # Prints kernel diagnostics above the installation output pane.
            def self.kernelResolutionMessage(message : String)
                text = colourKernelSymbols(text: message)
                white = Colorize.with.fore(ISM::Core::Colour::Default::White)
                text = text.gsub(Default::ForegroundColourReset, "#{Default::ForegroundColourReset}#{white.ansi_escape}")
                printTaskNotification(message: text.colorize(ISM::Core::Colour::Default::White).to_s)
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            # Accepts explicit approval and defaults to no on EOF or redirected input.
            def self.kernelResolutionAgreement(question : String, terminal : Bool = Terminal.isInteractive && STDIN.tty?) : Bool
                if !terminal
                    return false
                end

                printQuestion(question: question)
                answer = STDIN.gets

                if answer
                    answer = answer.strip.downcase
                end
                return answer == "y" || answer == "yes"
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            # Reads a tristate build mode. Redirected runs and an empty reply use built-in.
            # Example: a reply of module requests m; EOF cancels without applying a change.
            def self.kernelOptionEnableMode(terminal : Bool = Terminal.isInteractive && STDIN.tty?) : String?
                if !terminal
                    return "y"
                end

                Display.heading("Select the new mode")
                puts "    #{"1".colorize(Colour::Default::Amber)}    Built into the kernel"
                puts "    #{"2".colorize(Colour::Default::Amber)}    Loadable module"
                puts
                loop do
                    print "  How should this option be enabled?  ".colorize(Colour::Default::Yellow),
                          "1".colorize(Colour::Default::Amber), " / ", "2 ".colorize(Colour::Default::Amber)
                    STDOUT.flush
                    answer = STDIN.gets

                    if !answer
                        puts
                        return nil
                    end

                    case answer.strip.downcase
                    when "2", "m", "module"
                        return "m"
                    when "", "1", "b", "y", "built-in", "builtin"
                        return "y"
                    else
                        kernelResolutionMessage(message: Default::KernelOptionEnableChoiceHelpText)
                    end
                end
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            # Reads a value without trimming any string content.
            def self.readKernelOptionValue(prompt : String) : String?
                STDOUT.print(prompt.colorize(ISM::Core::Colour::Default::Amber))
                STDOUT.flush
                answer = STDIN.gets(chomp: true)

                if !answer
                    puts
                end

                return answer
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            def self.usedKernelReplacements(used : Hash(String, String))
                if used.empty?
                    return
                end

                runningSubProcess(Default::UsingKernelReplacements)
                used.each do |original, replacement|
                    runningSubProcess(colourKernelSymbols("CONFIG_#{original} -> CONFIG_#{replacement}"))
                end
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            # Gives kernel symbols the same red as software versions.
            def self.colourKernelSymbols(text : String) : String
                return text.gsub(Default::KernelSymbolPattern) do |symbol|
                    symbol.colorize(ISM::Core::Colour::Default::SoftwareVersion).to_s
                end
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            # Leaves a blank line before the result outside the installation pane.
            def self.kernelResolutionStatus(solved : Bool)
                if solved
                    status = Default::KernelSolved.colorize(ISM::Core::Colour::Default::Green)
                    text = "#{Default::KernelConfigurationSaved} #{status}"
                else
                    text = Default::KernelFailed.colorize(ISM::Core::Colour::Default::Red)
                end

                printTaskNotification(message: "\n#{text}")
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            # Reports the selected symbol and value using the standard setting notification.
            # Example: a green square precedes Enabled CONFIG_USB with value m.
            def self.kernelOptionChangeStatus(symbol : String, value : String?, enabled : Bool, saved : Bool)
                colour = ISM::Core::Colour::Default::SoftwareVersion
                label = ("CONFIG_#{symbol.lchop("CONFIG_")}").colorize(colour)

                if value
                    setting = value.colorize(colour)

                    if saved
                        result = enabled ? Default::KernelOptionEnabledText : Default::KernelOptionDisabledText
                    else
                        result = Default::KernelOptionResultFailureText
                    end
                    message = result % {label, setting}
                else
                    message = Default::KernelOptionResultNoValueText % {label}
                end

                puts
                runningProcess(message: message, failed: !saved)
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            # Asks for a Boolean change and returns only the chosen action and symbol.
            def self.readKernelEdit(symbols : Array(String)) : String?
                loop do
                    printQuestion(question: Default::KernelEditQuestion, choices: Default::KernelEditChoices)
                    action = STDIN.gets

                    if !action
                        return nil
                    end

                    case action.strip.downcase
                    when "e", "enable"
                        symbol = readKernelSymbol(prompt: Default::KernelEnablePrompt, symbols: symbols)

                        if symbol
                            return "e #{symbol}"
                        end
                        return nil
                    when "d", "disable"
                        symbol = readKernelSymbol(prompt: Default::KernelDisablePrompt, symbols: symbols)

                        if symbol
                            return "d #{symbol}"
                        end
                        return nil
                    when "", "q", "quit"
                        return nil
                    end
                end
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            # Shows the candidates in the same order used by the number prompt.
            def self.kernelReplacementList(symbols : Array(String))
                symbols.each_with_index do |symbol, index|
                    number = (index + 1).to_s.colorize(ISM::Core::Colour::Default::Green)
                    kernelResolutionMessage(message: Default::KernelReplacementNumberFormat % {number, symbol})
                end
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            # Reads a numbered choice on the terminal. An empty answer cancels.
            def self.readKernelReplacementNumber : String?
                STDOUT.print(Default::KernelReplacementNumberPrompt.colorize(ISM::Core::Colour::Default::Amber))
                STDOUT.flush
                return STDIN.gets(chomp: true)
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            @@kernelInputMode : LibC::Termios? = nil

            # Restores the exact input mode if an exit occurs inside the raw symbol editor.
            def self.restoreKernelInputMode
                mode = @@kernelInputMode

                if mode
                    savedMode = mode.not_nil!
                    LibC.tcsetattr(STDIN.fd, LibC::TCSANOW, pointerof(savedMode))
                    @@kernelInputMode = nil
                end
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            # Reads a single symbol with Tab completion and restores normal input on exit.
            def self.readKernelSymbol(prompt : String, symbols : Array(String)) : String?
                if !Terminal.supportsAnimation
                    STDOUT.print(prompt)
                    STDOUT.flush
                    return STDIN.gets(chomp: true)
                end

                entry = ""
                listMatches = false
                mode = LibC::Termios.new

                if LibC.tcgetattr(STDIN.fd, pointerof(mode)) == 0
                    @@kernelInputMode = mode
                end

                STDIN.raw do |input|
                    drawKernelSymbol(prompt: prompt, entry: entry, symbols: symbols)
                    loop do
                        key = input.read_byte

                        case key
                        when 9
                            entry, listMatches = completeKernelSymbol(entry: entry, symbols: symbols, listMatches: listMatches)
                        when 10, 13
                            STDOUT.print("\r\n")
                            STDOUT.flush
                            return entry
                        when nil, 3, 4, 27
                            STDOUT.print("\r\n")
                            STDOUT.flush
                            return nil
                        when 8, 127
                            if !entry.empty?
                                entry = entry[0...-1]
                            end
                            listMatches = false
                        when 21
                            entry = ""
                            listMatches = false
                        else
                            if kernelSymbolKey?(key: key) && entry.bytesize < Default::KernelSymbolInputLimit
                                entry += key.chr
                                listMatches = false
                            end
                        end
                        drawKernelSymbol(prompt: prompt, entry: entry, symbols: symbols)
                    end
                end
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            ensure
                restoreKernelInputMode
            end

            # Accepts the characters that can occur in a Kconfig symbol.
            private def self.kernelSymbolKey?(key : UInt8) : Bool
                return (48..57).includes?(key) || (65..90).includes?(key) || (97..122).includes?(key) || key == 95
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            # Completes a unique name or common prefix, then lists matches on a second Tab.
            private def self.completeKernelSymbol(entry : String, symbols : Array(String), listMatches : Bool) : Tuple(String, Bool)
                matches = symbols.select { |symbol| symbol.starts_with?(entry) }

                if matches.empty?
                    STDOUT.print("\a")
                    return {entry, false}
                end

                prefix = commonKernelSymbolPrefix(first: matches.first, last: matches.last)

                if prefix.bytesize > entry.bytesize || matches.size == 1
                    return {prefix, false}
                end

                if listMatches
                    STDOUT.print("\r\n")
                    matches.first(Default::KernelCompletionLimit).each do |symbol|
                        STDOUT.print("#{colourKernelSymbols(text: symbol)}\r\n")
                    end
                    if matches.size > Default::KernelCompletionLimit
                        STDOUT.print("#{Terminal::Default::Ellipsis}\r\n")
                    end
                end

                return {entry, true}
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            # Sorted names place all differences between the first and last match.
            private def self.commonKernelSymbolPrefix(first : String, last : String) : String
                length = 0

                while length < first.bytesize && length < last.bytesize && first.byte_at(length) == last.byte_at(length)
                    length += 1
                end
                return first.byte_slice(0, length)
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            # Marks complete editable names green and all other input red.
            # Example: CONFIG_US stays red until the input matches CONFIG_USB.
            private def self.drawKernelSymbol(prompt : String, entry : String, symbols : Array(String))
                if symbols.includes?(entry)
                    colour = ISM::Core::Colour::Default::Green
                else
                    colour = ISM::Core::Colour::Default::Red
                end

                width = calculationWidth
                label = Terminal.fit(text: prompt, width: Math.max(0, width - Math.min(entry.size + 1, 16)))
                available = Math.max(0, width - Terminal.displayWidth(text: label))
                visible = entry[Math.max(0, entry.size - available)..]
                STDOUT.print("\r\e[2K#{label.colorize(Colour::Default::Amber)}#{visible.colorize(colour)}")
                STDOUT.flush
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            def self.errorHeading(title : String, installation : Bool = false) : String
                unless Colorize.enabled?
                    return (installation ? "  #{title}" : title)
                end
                heading = " #{title} ".colorize(Colour::Default::White).back(Colour::Default::ErrorBackground).to_s
                installation ? "  #{heading}" : heading
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            def self.internalError(error : String, path : String)
                taskBuildError(error: error, path: path)
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            def self.informationsTitle(name : String, version : String)
                limit = name.size+version.size+2
                text = "#{name.colorize(ISM::Core::Colour::Default::Green)} /#{version.colorize(ISM::Core::Colour::Default::SoftwareVersion)}/"

                separatorText = "-" * (limit + 1)
                separatorText = "#{separatorText.colorize(ISM::Core::Colour::Default::Green)}"

                puts
                puts separatorText
                puts text
                puts separatorText
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            def self.information(message : String)
                puts "[#{"Info".colorize(ISM::Core::Colour::Default::Green)}] #{message}"
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            def self.informationCode(message : String)
                puts "#{message.colorize(ISM::Core::Colour::Default::Magenta).back(ISM::Core::Colour::Default::MessageBackground)}"
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            def self.download(softwareInformation : Software::Information)
                runningProcess("#{Default::DownloadText}#{softwareInformation.name.colorize(ISM::Core::Colour::Default::Green)}")
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            def self.downloadAddition(archive : String)
                runningSubProcess(Default::DownloadAdditionText % archive.colorize(Colour::Default::Green))
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            def self.setupChrootPermissions
                runningSubProcess(Default::SetupChrootPermissionsText)
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            def self.applyBootstrapSecurityMaps(deferUnavailableAccounts : Bool)
                if deferUnavailableAccounts
                    runningSubProcess(Default::RestoreInstalledSecurityMapsText)
                else
                    runningSubProcess(Default::FinishInstalledSecurityMapsText)
                end
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            def self.mountChrootPath(path : String)
                runningSubProcess(Default::MountTargetText % path.colorize(Colour::Default::Red))
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            def self.prepareChrootNetwork
                runningSubProcess(Default::PrepareChrootNetworkText)
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            def self.check(softwareInformation : Software::Information)
                runningProcess("#{Default::CheckText}#{softwareInformation.name.colorize(ISM::Core::Colour::Default::Green)}")
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            def self.checkIntegrity
                runningSubProcess("#{Default::CheckIntegrityText.colorize(ISM::Core::Colour::Default::Green)}")
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            def self.checkAuthenticity
                runningSubProcess("#{Default::CheckAuthenticityText.colorize(ISM::Core::Colour::Default::Green)}")
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            def self.checkIntegrityFile(file : String)
                runningSubProcess("#{Default::CheckIntegrityFileText} #{file.colorize(ISM::Core::Colour::Default::Green)}")
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            def self.checkAuthenticityFile(file : String)
                runningSubProcess("#{Default::CheckAuthenticityFileText} #{file.colorize(ISM::Core::Colour::Default::Green)}")
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            def self.extract(softwareInformation : Software::Information)
                runningProcess("#{Default::ExtractText}#{softwareInformation.name.colorize(ISM::Core::Colour::Default::Green)}")
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            def self.extractAdditions
                runningProcess(Default::ExtractAdditionsText)
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            def self.patch(softwareInformation : Software::Information)
                runningProcess("#{Default::PatchText}#{softwareInformation.name.colorize(ISM::Core::Colour::Default::Green)}")
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            def self.applyingPatch(entry : PatchInformation::Entry)
                label = entry.local ? Default::LocalPatchText : Default::ApplyingPatchText
                runningSubProcess("#{label}#{entry.information.id.colorize(Colour::Default::Yellow)}")
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            def self.prepare(softwareInformation : Software::Information)
                runningProcess("#{Default::PrepareText}#{softwareInformation.name.colorize(ISM::Core::Colour::Default::Green)}")
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            def self.configure(softwareInformation : Software::Information)
                runningProcess("#{Default::ConfigureText}#{softwareInformation.name.colorize(ISM::Core::Colour::Default::Green)}")
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            def self.build(softwareInformation : Software::Information)
                runningProcess("#{Default::BuildText}#{softwareInformation.name.colorize(ISM::Core::Colour::Default::Green)}")
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            def self.prepareInstallation(softwareInformation : Software::Information)
                runningProcess("#{Default::PrepareInstallationText}#{softwareInformation.name.colorize(ISM::Core::Colour::Default::Green)}")
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            def self.stripFiles
                runningSubProcess(Default::StripFilesText)
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            def self.applySecurityMap
                runningSubProcess(Default::ApplySecurityMapText)
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            def self.deploy
                runningSubProcess(Default::DeployText)
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            def self.updateSystemCache
                runningSubProcess(Default::UpdateSystemCacheText)
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            def self.install(softwareInformation : Software::Information)
                runningProcess("#{Default::InstallText}#{softwareInformation.name.colorize(ISM::Core::Colour::Default::Green)}")
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            def self.updateKernelOptionsDatabase(softwareInformation : Software::Information)
                green = ISM::Core::Colour::Default::Green
                marker = Default::ProcessNotificationCharacters.colorize(green)
                name = softwareInformation.name.colorize(green)
                printTaskNotification(message: "#{marker} #{Default::UpdateKernelOptionsDatabaseText}#{name}")
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            def self.recordNeededKernelOptions
                kernelName = (Ism.selectedKernel.name == "" ? Default::FuturKernelText : Ism.selectedKernel.name )

                runningProcess("#{Default::RecordNeededKernelOptionsText}#{kernelName.colorize(ISM::Core::Colour::Default::Green)}")
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            def self.clean(softwareInformation : Software::Information)
                runningProcess("#{Default::CleanText}#{softwareInformation.name.colorize(ISM::Core::Colour::Default::Green)}")
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            def self.uninstall(softwareInformation : Software::Information)
                runningProcess("#{Default::UninstallText}#{softwareInformation.name.colorize(ISM::Core::Colour::Default::Green)}")
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            def self.downloadError(link : String, error = nil)
                self.error("#{Default::ErrorDownloadText}#{link}", error, title: "Download failed")
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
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
                    environmentText = "#{Default::ErrorRunSystemCommandText3}#{environment.keys.join(" ")}"
                end

                if !environmentFilePath.empty?
                    environmentFilePathText = "#{Default::ErrorRunSystemCommandText4}#{environmentFilePath}"
                end

                message = "#{argumentText}#{pathText}#{environmentText}#{environmentFilePathText}"

                if InstallationOutput.taskToken
                    InstallationOutput.sendTaskTrace(frames: caller, reason: message, command: true)
                end

                self.error(message, error, title: "System command failed")
                InstallationOutput.signalTaskNotification(event: InstallationOutput::Default::ReportEnd)
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            def self.noMatchFound(wrongArguments : Array(String))
                error(Default::NoMatchFound + wrongArguments.join(", "), nil, title: "Software unavailable", action: Default::NoMatchFoundAdvice)
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            def self.softwareNotInstalled(wrongArguments : Array(String))
                error(Default::SoftwareNotInstalled + wrongArguments.join(", "), nil, title: "Removal cannot start", action: nil)
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            def self.noVersionAvailable(wrongArguments : Array(String))
                error(Default::NoVersionAvailable + wrongArguments.join(", "), nil, title: "No compatible version", action: Default::NoVersionAvailableAdvice)
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            def self.noUpdatesAvailable
                puts "#{Default::NoUpdate.colorize(ISM::Core::Colour::Default::Green)}"
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            def self.noCleaningRequired
                puts "#{Default::NoCleaningRequiredMessage.colorize(ISM::Core::Colour::Default::Green)}"
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            def self.softwareStillRequired(wrongArguments : Array(String))
                error(Default::SoftwareNeeded + wrongArguments.join(", "), nil, title: "Removal blocked", action: nil)
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            def self.skippedUpdates
                puts "#{Default::SkippedUpdatesText.colorize(ISM::Core::Colour::Default::Yellow)}"
                puts
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            # Formats the options for one dependency or installation plan entry.
            # Example: active options appear in red inside the braces.
            private def self.colouredOptions(options) : String
                return String.build do |output|
                    output << "{ "

                    if options.empty?
                        output << "#{CommandLine::Default::NoOptionText} ".colorize(ISM::Core::Colour::Default::DarkGray)
                    end

                    options.each do |option|
                        colour = option.active ? ISM::Core::Colour::Default::Red : ISM::Core::Colour::Default::Blue
                        output << option.name.colorize(colour) << ' '
                    end

                    output << '}'
                end
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            def self.ambiguousSearch(matches : Array(String))
                error(matches.join(", "), nil, title: "Ambiguous software name", action: "Specify the port and software name.")
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            def self.unconfiguredSystemComponent(component : Software::Information)
                error("Select a provider for #{component.name}.", nil, title: "Component selection required")
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            def self.unavailableDependency(software : Software::Information, dependency : Software::Information, allowTitle = true)
                puts

                if allowTitle
                    puts errorHeading("Dependency unavailable", installation: true)
                    puts "\n"
                end

                dependencyText = "#{dependency.fullName.colorize(ISM::Core::Colour::Default::Magenta)} /#{colourVersionComparisons(dependency.version, Colour::Default::SoftwareVersion)}/ "

                optionsText = colouredOptions(options: dependency.options)

                missingDependencyText = "#{Default::UnavailableText2.colorize(ISM::Core::Colour::Default::Red)}"

                softwareText = "#{software.fullName.colorize(ISM::Core::Colour::Default::Green)} /#{software.version.colorize(ISM::Core::Colour::Default::SoftwareVersion)}/"

                puts "\t#{dependencyText}#{optionsText}#{missingDependencyText}#{softwareText}\n"

                if allowTitle
                    puts "\n"
                end
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            def self.inextricableDependencies(treeArrays : Array(Array(Software::Information)))
                dependencyChains = Array(Array(Software::Information)).new

                    #TO DO ?
                    dependencyChains = treeArrays

                    puts
                    puts errorHeading("Dependency resolution failed", installation: true)
                    puts "\n"

                    #Now we print each chains with in highlight the first and last one
                    dependencyChains.each do |chain|

                        chain.each_with_index do |software, index|
                            if index == 0
                                color = ISM::Core::Colour::Default::Green
                            else
                                color = ISM::Core::Colour::Default::Magenta
                            end

                            softwareText = "#{software.fullName.colorize(color)} /#{software.version.colorize(ISM::Core::Colour::Default::SoftwareVersion)}/ "
                            optionsText = colouredOptions(options: software.options)

                            puts "\t#{softwareText} #{optionsText}\n"
                        end

                        puts "\n"

                    end

                    puts "\n"
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            def self.missingSelectedDependencies(fullName : String, version : String, dependencySelection : Array(Array(String)))
                puts errorHeading("Dependency selection required", installation: true)
                puts "\n"

                puts "#{fullName.colorize(ISM::Core::Colour::Default::Magenta)} /#{version.colorize(ISM::Core::Colour::Default::SoftwareVersion)}/ "

                dependencySelection.each do |selection|
                    dependencySet = selection.map { |entry| "#{(entry[0..entry.index(":")])[0..-2].colorize(ISM::Core::Colour::Default::Red)}:#{entry.gsub(entry[0..entry.index(":")],"").colorize(ISM::Core::Colour::Default::Green)}" }

                    puts "\t#{Default::MissingSelectionText.colorize(ISM::Core::Colour::Default::Magenta)} #{dependencySet.join(" | ")}"
                end

                puts "\n"
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            # Prints software and options, with installation statuses when supplied.
            # Example: an installation status of :new adds the existing New label.
            def self.temporaryInstallation
                puts Default::TemporaryNotice.colorize(Colour::Default::Amber)
                puts
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            def self.softwareList(neededSoftwares : Array(Software::Information), installationStatuses : Array(Symbol)? = nil, temporary : Bool = false)
                puts "\n"

                index = 0

                while index < neededSoftwares.size
                    software = neededSoftwares[index]
                    softwareText = "#{ISM::Port.colouredDisplayName(name: software.port)}:#{software.name.colorize(ISM::Core::Colour::Default::Green)} /#{software.version.colorize(ISM::Core::Colour::Default::SoftwareVersion)}/"
                    optionsText = colouredOptions(options: software.options)

                    additionalText = ""

                    if installationStatuses
                        status = installationSoftwareStatusText(software: software, status: installationStatuses[index])
                        additionalText = "(#{"#{software.type}:".colorize(ISM::Core::Colour::Default::BrightMagenta)} #{status})"
                    end

                    if temporary && Ism.softwareIsRequestedSoftware(software) && !software.passEnabled
                        additionalText += Default::TemporaryLabel.colorize(Colour::Default::Amber).to_s
                    end

                    puts "\t#{softwareText} #{optionsText} #{additionalText}\n"
                    Ism.registry.labels(software).each do |label|
                        puts "\t    Component: #{label.colorize(Colour::Default::BrightMagenta)}"
                    end
                    index += 1
                end

                puts "\n"
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            # Formats the installation status for a software list entry.
            # Example: :buildingPhase includes the enabled pass number.
            private def self.installationSoftwareStatusText(software : Software::Information, status : Symbol) : String
                case status
                when :codependency
                    "#{Default::RebuildDueOfCodependencyText.colorize(ISM::Core::Colour::Default::Yellow)}"
                when :new
                    "#{Default::NewText.colorize(ISM::Core::Colour::Default::Yellow)}"
                when :downgrade, :update
                    action = status == :downgrade ? Default::DowngradeText : Default::UpdateText
                    previous = Ism.replacedVersion(software: software)

                    if previous
                        return Default::ReplaceVersionText % {action.colorize(Colour::Default::Yellow), previous.version.colorize(Colour::Default::SoftwareVersion)}
                    end

                    return action.colorize(Colour::Default::Yellow).to_s
                when :additionalVersion
                    "#{Default::AdditionalVersionText.colorize(ISM::Core::Colour::Default::Yellow)}"
                when :buildingPhase
                    "#{Default::BuildingPhaseText.colorize(ISM::Core::Colour::Default::Yellow)} #{software.getEnabledPassNumber.colorize(ISM::Core::Colour::Default::Yellow)}"
                when :optionUpdate
                    "#{Default::OptionUpdateText.colorize(ISM::Core::Colour::Default::Yellow)}"
                when :rebuild
                    "#{Default::RebuildText.colorize(ISM::Core::Colour::Default::Yellow)}"
                else
                    ""
                end
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            # Shares the CLI's green yes and red no across confirmation prompts.
            private def self.confirmationChoices : String
                yes = CommandLine::Default::YesReplyOption.colorize(ISM::Core::Colour::Default::Green)
                no = CommandLine::Default::NoReplyOption.colorize(ISM::Core::Colour::Default::Red)
                return "[#{yes}/#{no}]"
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            def self.printWarningQuestion(question : String)
                title = Colorize.enabled? ? " #{question} ".colorize(Colour::Default::WarningForeground).back(Colour::Default::WarningBackground).to_s : question
                STDOUT.puts
                STDOUT.print("#{title} #{confirmationChoices} ")
                STDOUT.flush
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            # Prints a green question. Custom choices use green for the entire bracket contents.
            def self.printQuestion(question : String, choices : String? = nil, highlight : Bool = false)
                if choices
                    replies = "[#{choices.colorize(ISM::Core::Colour::Default::Green)}]"
                else
                    replies = confirmationChoices
                end

                label = if highlight && Colorize.enabled?
                            "  " + " #{question} ".colorize(:black).back(Colour::Default::Green).to_s
                        else
                            question.colorize(Colour::Default::Green).to_s
                        end
                STDOUT.print("#{label} #{replies} ")
                STDOUT.flush
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            # Each replacement choice names the exact release. The last choice keeps all versions.
            def self.versionChoice(incoming : Software::Information, versions : Array(Software::Information))
                puts
                puts Default::VersionChoiceTitle % incoming.colouredFullVersionName

                versions.each_with_index do |previous, index|
                    action = Default::UpgradeText

                    if SemanticVersion.parse(incoming.version) < SemanticVersion.parse(previous.version)
                        action = Default::DowngradeText
                    end

                    puts "[#{(index + 1).colorize(Colour::Default::Green)}] #{action} #{previous.colouredFullVersionName}"
                end

                last = versions.size + 1
                puts "[#{last.colorize(Colour::Default::Green)}] #{Default::ParallelInstallationText}"
                printQuestion(question: Default::VersionChoiceQuestion, choices: (1..last).to_a.join("/"))
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            # Identifies an existing installation before asking for an explicit reinstall.
            def self.reinstallQuestion(software : Software::Information)
                question = Default::ReinstallQuestion % {software.fullVersionName}
                printQuestion(question: question)
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            # Use the singular noun for exactly one package.
            def self.softwareCountNoun(count : Int) : String
                return count == 1 ? Default::SingularSoftwareText : Default::PluralSoftwareText
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            # Formats a confirmation summary while retaining its blank line before the prompt.
            private def self.softwareCountSummary(count : Int32, format : String) : String
                return "#{(format % {count, softwareCountNoun(count: count)})}\n"
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            def self.installationQuestion(softwareNumber : Int32)
                summaryText = softwareCountSummary(count: softwareNumber, format: Default::InstallSummaryText)
                puts "#{summaryText.colorize(ISM::Core::Colour::Default::Green)}"

                printQuestion(question: Default::InstallQuestion, highlight: true)
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            def self.uninstallationQuestion(softwareNumber : Int32, includesUnneeded : Bool = true)
                summary = includesUnneeded ? Default::UninstallSummaryText : Default::UninstallRequestedSummaryText
                summaryText = softwareCountSummary(count: softwareNumber, format: summary)

                puts "#{summaryText.colorize(ISM::Core::Colour::Default::Green)}"

                printQuestion(question: Default::UninstallQuestion, highlight: true)
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            def self.updateQuestion(softwareNumber : Int32)
                summaryText = softwareCountSummary(count: softwareNumber, format: Default::UpdateSummaryText)

                puts "#{summaryText.colorize(ISM::Core::Colour::Default::Green)}"

                printQuestion(question: Default::UpdateQuestion, highlight: true)
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            def self.accountAction(index : Int32, limit : Int32, action : String, name : String)
                puts "#{installationCounter(index, limit)} #{action} #{name.colorize(Colour::Default::Green)}\n"
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            # Prints the installation counter before the software details.
            # Example: [1 / 3] Installing @Port:Firefox /145.0.0/.
            def self.softwareInstallationStarted(index : Int32, limit : Int32, port : String, name : String, version : String, passNumber = 0)
                counter = installationCounter(index: index, limit: limit)
                label = installationSoftwareLabel(port: port, name: name, version: version, passNumber: passNumber)
                puts "#{counter} #{CommandLine::Default::InstallingText} #{label}\n\n"
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            # Prints the matching completion notification without arrow markers.
            # Example: [1 / 3] @Port:Firefox /145.0.0/ is installed.
            def self.softwareInstallationCompleted(index : Int32, limit : Int32, port : String, name : String, version : String, passNumber = 0)
                counter = installationCounter(index: index, limit: limit)
                label = installationSoftwareLabel(port: port, name: name, version: version, passNumber: passNumber)
                puts "\n#{counter} #{label} #{Default::InstalledText}\n"
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            # Uses the established amber and light-red colours for the two numbers.
            # Example: the first number in [1 / 3] stays amber throughout the installation.
            private def self.installationCounter(index : Int32, limit : Int32) : String
                return "[#{(index + 1).to_s.colorize(ISM::Core::Colour::Default::Amber)} / #{limit.to_s.colorize(ISM::Core::Colour::Default::BrightRed)}]"
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            # Formats the port, name, optional pass and version using the existing colours.
            # Example: an enabled build pass appears between the name and version.
            def self.installationSoftwareLabel(port : String, name : String, version : String, passNumber : Int32) : String
                pass = ""

                if passNumber != 0
                    pass = " (Pass#{passNumber})"
                end

                return "#{ISM::Port.colouredDisplayName(name: port)}:#{name.colorize(ISM::Core::Colour::Default::Green)}#{pass.colorize(ISM::Core::Colour::Default::Yellow)} /#{version.colorize(ISM::Core::Colour::Default::SoftwareVersion)}/"
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            def self.softwareUninstallationStarted(index : Int32, limit : Int32, port : String, name : String, version : String)
                puts    "\n#{"<<".colorize(ISM::Core::Colour::Default::BrightMagenta)} [#{(index + 1).to_s.colorize(ISM::Core::Colour::Default::Amber)} / #{limit.to_s.colorize(ISM::Core::Colour::Default::BrightRed)}] #{CommandLine::Default::UninstallingText} #{ISM::Port.colouredDisplayName(name: port)}:#{name.colorize(ISM::Core::Colour::Default::Green)} /#{version.colorize(ISM::Core::Colour::Default::SoftwareVersion)}/\n\n"
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            def self.softwareUninstallationCompleted(index : Int32, limit : Int32, port : String, name : String, version : String)
                puts
                puts    "#{ISM::Port.colouredDisplayName(name: port)}:#{name.colorize(ISM::Core::Colour::Default::Green)} /#{version.colorize(ISM::Core::Colour::Default::SoftwareVersion)}/ #{Default::UninstalledText} [#{(index + 1).to_s.colorize(ISM::Core::Colour::Default::Amber)} / #{limit.to_s.colorize(ISM::Core::Colour::Default::BrightRed)}] #{">>".colorize(ISM::Core::Colour::Default::BrightMagenta)}\n"
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            struct InstallationResult

                getter name : String
                getter version : String
                getter buildTime : Time::Span

                def initialize(@name : String, @version : String, @buildTime : Time::Span)
                end

                def copy_with(name _name = @name, version _version = @version, buildTime _buildTime = @buildTime)
                    return self.class.new(name: _name, version: _version, buildTime: _buildTime)
                rescue ismFailure
                    ISM::Error.propagate(ismFailure)
                end

            end

            # Prints the same one-row teal band for a separator or report heading.
            # Example: Installation Complete appears in white on the teal band.
            def self.installationBand(text : String, terminal : Bool)
                if !terminal
                    puts text
                    return
                end

                columns, _ = outputTerminalSize
                gap = 0

                if columns > 2
                    gap = 1
                end

                width = Math.max(columns - gap * 2, 1)

                if !Colorize.enabled? && text.empty?
                    puts "#{" " * gap}#{"-" * width}"
                    return
                end

                label = fitCalculationText(text: text, width: width)
                puts "#{" " * gap}#{Terminal.padded(text: label, width: width).colorize(ISM::Core::Colour::Default::White).back(ISM::Core::Colour::Default::InstallationBandBackground)}"
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            # Displays measured build times, installation times, totals and the log directory.
            # Example: each completed software gets its own row in the final report.
            def self.installationDetails(results : Array(InstallationResult), startedAt : Time, finishedAt : Time,
                                         elapsed : Time::Span, directoryNumber : UInt128, symlinkNumber : UInt128,
                                         fileNumber : UInt128, totalSize : UInt128, logPath : String,
                                         libraryReport : LibraryDependencies::RuntimeReport = LibraryDependencies::RuntimeReport.new,
                                         restartReport : LibraryRestarts::Report = LibraryRestarts::Report.new)
                puts
                nameWidth = 15
                versionWidth = 16

                results.each do |entry|
                    nameWidth = Math.max(nameWidth, entry.name.size + 2)
                    versionWidth = Math.max(versionWidth, entry.version.size + 2)
                end

                puts "#{ISM::Core::Notification::Default::InstallationSoftwareHeading.ljust(nameWidth).colorize(ISM::Core::Colour::Default::Green)}#{ISM::Core::Notification::Default::InstallationVersionHeading.ljust(versionWidth).colorize(ISM::Core::Colour::Default::Green)}#{ISM::Core::Notification::Default::InstallationBuildTimeHeading.ljust(16).colorize(ISM::Core::Colour::Default::Green)}#{ISM::Core::Notification::Default::InstallationResultHeading.colorize(ISM::Core::Colour::Default::Green)}"
                puts

                results.each do |entry|
                    duration = installationDuration(duration: entry.buildTime)
                    puts "#{entry.name.ljust(nameWidth).colorize(ISM::Core::Colour::Default::Green)}#{entry.version.ljust(versionWidth).colorize(ISM::Core::Colour::Default::SoftwareVersion)}#{duration.ljust(16)}#{ISM::Core::Notification::Default::InstallationInstalledResult.colorize(ISM::Core::Colour::Default::Green)}"
                end

                puts
                valueColour = ISM::Core::Colour::Default::Amber
                puts (ISM::Core::Notification::Default::StartedLabel % {(startedAt.to_s("%Y-%m-%d %H:%M:%S %Z")).colorize(valueColour)})
                puts (ISM::Core::Notification::Default::FinishedLabel % {(finishedAt.to_s("%Y-%m-%d %H:%M:%S %Z")).colorize(valueColour)})
                puts (ISM::Core::Notification::Default::TotalElapsedTimeLabel % {installationDuration(duration: elapsed).colorize(valueColour)})
                puts (ISM::Core::Notification::Default::InstalledSizeLabel % {totalSize.humanize_bytes(unit_separator: " ").colorize(valueColour)})
                countColour = ISM::Core::Colour::Default::SoftwareVersion
                puts (ISM::Core::Notification::Default::InstallationFileCountSummary % {fileNumber.colorize(countColour), directoryNumber.colorize(countColour), symlinkNumber.colorize(countColour)})
                puts (ISM::Core::Notification::Default::BuildLogsLabel % {logPath.colorize(ISM::Core::Colour::Default::Green)})
                puts
                if libraryReport.problems.empty?
                    puts (Default::InstallationSuccessSummary % {results.size}).colorize(Colour::Default::Green)
                end

                runtimeLibraryReport(report: libraryReport)
                libraryRestartReport(report: restartReport)
                puts
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            # Show each process once with all of its outdated libraries. Never restart it here.
            # Example: one server may still map both the previous TLS and crypto libraries.
            def self.libraryRestartReport(report : LibraryRestarts::Report)
                count = report.processes.size

                if count > 0
                    puts
                    heading = Default::RestartOneProcess

                    if count > 1
                        heading = Default::RestartSeveralProcesses % count
                    end

                    puts heading.colorize(Colour::Default::Amber)
                    report.processes.keys.sort.each_with_index do |pid, index|
                        name, libraries = report.processes[pid]
                        puts
                        puts (Default::RestartProcess % {(index + 1).colorize(Colour::Default::Green),
                                                        name.inspect.colorize(Colour::Default::Green),
                                                        pid.colorize(Colour::Default::Amber)})
                        libraries.each do |path|
                            puts (Default::RestartLibrary % path.inspect.colorize(Colour::Default::SoftwareVersion))
                        end
                    end

                    puts
                    puts Default::RestartAdvice.colorize(Colour::Default::Amber)
                end

                if report.incomplete
                    puts
                    puts Default::RestartScanIncomplete.colorize(Colour::Default::Amber)
                end
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            # Keep review suggestions separate from missing dependencies.
            # Example: two major versions in one load chain warrant a compatibility check.
            def self.runtimeLibraryReport(report : LibraryDependencies::RuntimeReport)
                if !report.problems.empty?
                    puts errorHeading(Default::LibraryProblems, installation: true)
                    report.problems.to_a.sort.each do |finding|
                        puts (Default::LibraryFinding % finding)
                    end
                end

                if !report.warnings.empty?
                    puts
                    puts Default::LibraryWarnings.colorize(Colour::Default::Amber)
                    report.warnings.to_a.sort.each do |finding|
                        puts (Default::LibraryFinding % finding)
                    end
                end
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            # Formats elapsed time with hours, minutes and seconds.
            # Example: a 65-second build shows 1 min 05 s.
            private def self.installationDuration(duration : Time::Span) : String
                seconds = duration.total_seconds.to_i64
                hours = seconds // 3600
                minutes = (seconds // 60) % 60
                remainder = seconds % 60

                if hours > 0
                    return (ISM::Core::Notification::Default::HoursMinutesSecondsFormat % {hours, minutes.to_s.rjust(2, '0'), remainder.to_s.rjust(2, '0')})
                end

                if minutes > 0
                    return (ISM::Core::Notification::Default::MinutesSecondsFormat % {minutes, remainder.to_s.rjust(2, '0')})
                end

                return (ISM::Core::Notification::Default::SecondsFormat % {remainder})
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            # Prints the key identity in the software search layout.
            # Example: list prefixes the author, email and URL with an entry number.
            def self.keyringPublicKey(entry : ISM::Software::PublicKey, number : Int32? = nil)
                if number
                    puts "[#{number.colorize(ISM::Core::Colour::Default::Green)}]"
                end

                puts (ISM::Core::Notification::Default::KeyAuthorLabel % {entry.author.inspect[1...-1].colorize(ISM::Core::Colour::Default::Green)})
                puts (ISM::Core::Notification::Default::KeyEmailLabel % {entry.email.inspect[1...-1].colorize(ISM::Core::Colour::Default::Green)})
                puts (ISM::Core::Notification::Default::KeyUrlLabel % {entry.url.inspect[1...-1].colorize(ISM::Core::Colour::Default::Green)})
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            # Displays a port key before asking the user to add it to the keyring.
            # Example: the prompt accepts the existing yes and no replies.
            def self.acceptPortPublicKeyQuestion(port : ISM::Port, entry : ISM::Software::PublicKey)
                puts
                Display.field("Port", port.name, Colour::Default::PortName)
                Display.field("Source", port.url, Colour::Default::Lavender)
                Display.heading("Public key")
                Display.field("Author", entry.author, Colour::Default::Green)
                Display.field("Email", entry.email, Colour::Default::Lavender)
                Display.field("Key URL", entry.url, Colour::Default::Purple)
                Display.confirm("Trust this public key?")
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            # Separates entries with the teal band and one blank line on each side.
            # Example: redirected searches use one blank line between entries.
            def self.separator(terminal : Bool = Terminal.supportsAnimation)
                puts

                if terminal
                    installationBand(text: "", terminal: terminal)
                    puts
                end
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            def self.calculationTitle
                Ism.startCalculationAnimation(title: Default::CalculationTitle)
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            def self.calculationDone
                print "#{Default::CalculationDoneText.colorize(ISM::Core::Colour::Default::Green)}\n"
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            # Draws a compiler frame using the same renderer as dependency and port calculations.
            # Example: Crystal progress shortens when the output terminal narrows.
            def self.taskCompilationProgress(frame : Int32)
                calculationProgress(title: Default::TaskCompilationText, text: CommandLine::Default::CompilationWaitingText, frame: frame)
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            # Redraws the whole animation to fit the available terminal columns.
            # Example: a narrow terminal shows shortened waiting text without the heading.
            def self.calculationProgress(title : String, text : String, frame : Int32)
                if !Terminal.supportsAnimation
                    return
                end

                width = calculationWidth
                prefix = calculationPrefix(title: title, width: width, minimumTextWidth: 12)
                text = fitCalculationText(text: text, width: width - prefix.size)

                if text.empty?
                    STDOUT.print("\r#{Default::CalculationTextColourReset}\e[2K#{prefix}\e[?25h")
                    STDOUT.flush
                    return
                end

                frameText, highlightedIndex, movingLeft = calculationSweep(text: text, frame: frame)
                # Keep the native cursor inside the fitted text, including the turnaround frame.
                cursorIndex = (highlightedIndex + (movingLeft ? -1 : 1)).clamp(0, text.size - 1)
                cursorColumn = prefix.size + cursorIndex + 1
                STDOUT.print("\e[?25l\r#{Default::CalculationTextColourReset}\e[2K#{prefix}#{frameText}#{Default::CalculationTextColourReset}\e[#{cursorColumn}G\e[?25h")
                STDOUT.flush
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            # Returns the rendered text, the highlighted character index and whether the sweep is moving left.
            # Example: on a leftward pass, the trail is drawn to the right of the highlight.
            private def self.calculationSweep(text : String, frame : Int32) : Tuple(String, Int32, Bool)
                length = text.size
                colour = Colour.animationColour(frame: frame + 1)

                if length == 1
                    return {text.colorize(colour).to_s, 0, false}
                end

                last = length - 1
                hold = Default::CalculationLeftEdgeFrames
                cycle = last * 2 + hold - 1
                step = frame % cycle

                if step < hold
                    if frame < hold
                        remainder = calculationIdleText(text: text[1..], cursorAtStart: true, colour: colour)
                        return {"#{text[0].colorize(colour)}#{remainder}", 0, false}
                    end

                    return {"#{text[0].colorize(colour)}#{" " * last}", 0, false}
                end

                distance = step - hold + 1

                if distance <= last
                    trailStart = Math.max(0, distance - 3)
                    trail = calculationTrail(text: text, first: trailStart, last: distance - 1, head: distance, frame: frame + 1)
                    remainder = calculationIdleText(text: text[(distance + 1)..], cursorAtStart: true, colour: colour)
                    return {"#{" " * trailStart}#{trail}#{text[distance].colorize(colour)}#{remainder}", distance, false}
                end

                position = cycle - step
                trailEnd = Math.min(last, position + 3)
                trail = calculationTrail(text: text, first: position + 1, last: trailEnd, head: position, frame: frame + 1)
                remainder = calculationIdleText(text: text[0, position], cursorAtStart: false, colour: colour)
                return {"#{remainder}#{text[position].colorize(colour)}#{trail}#{" " * (last - trailEnd)}", position, true}
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            # Draws up to three letters behind the highlight, fading with distance.
            # Example: the nearest letter is brightest, and the third is faintest.
            private def self.calculationTrail(text : String, first : Int32, last : Int32, head : Int32, frame : Int32) : String
                return String.build do |output|
                    (first..last).each do |index|
                        trailColour = Colour.animationColour(frame: frame, distance: (index - head).abs)
                        output << text[index].colorize(trailColour)
                    end
                end
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            # Colour the character beneath the native cursor without changing the terminal profile.
            private def self.calculationIdleText(text : String, cursorAtStart : Bool, colour : Colour::Value) : String
                if text.size <= 1
                    return text.colorize(colour).to_s
                end
                idle = Colour::Default::DarkGray

                if cursorAtStart
                    return "#{text[0].colorize(colour)}#{text[1..].colorize(idle)}"
                end

                return "#{text[0...-1].colorize(idle)}#{text[-1].colorize(colour)}"
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            # Removes the current animation and leaves room for the caller's final status.
            # Example: Done ! fits beside the heading only if the terminal is wide enough.
            def self.clearCalculationProgress(title : String)
                if !Terminal.supportsAnimation
                    return
                end

                width = calculationWidth
                prefix = calculationPrefix(title: title, width: width, minimumTextWidth: Default::CalculationDoneText.size)
                STDOUT.print("\r\e[2K#{prefix}\e[?25h")
                STDOUT.flush
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            # Replaces the progress line with the compilation result.
            # Example: redirected output receives one plain status line.
            def self.taskCompilationResult(success : Bool)
                text = success ? Default::CalculationDoneText : Default::TaskCompilationFailedText
                calculationResult(title: Default::TaskCompilationText, text: text, success: success)
                if success
                    STDOUT.puts
                end
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            # Prints the final calculation status using the current terminal width.
            # Example: a synchronization failure uses the same status styling as a task compilation failure.
            def self.calculationResult(title : String, text : String, success : Bool, fitToTerminal : Bool = true)
                if !Terminal.supportsAnimation
                    STDOUT.puts "#{title}#{text}"
                    STDOUT.flush
                    return
                end

                prefix = title

                if fitToTerminal
                    width = calculationWidth
                    prefix = calculationPrefix(title: title, width: width, minimumTextWidth: text.size)
                    text = fitCalculationText(text: text, width: width - prefix.size)
                end

                if success
                    STDOUT.puts "\r\e[2K#{prefix}#{text.colorize(ISM::Core::Colour::Default::Green)}"
                else
                    STDOUT.puts "\r\e[2K#{prefix}#{text.colorize(ISM::Core::Colour::Default::ErrorDetails)}"
                end

                STDOUT.flush
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            # Reads the current output terminal width without spawning a process.
            # Example: an 18-column terminal leaves 17 columns available for text.
            private def self.calculationWidth : Int32
                columns, _ = outputTerminalSize
                return Math.max(columns - 1, 0)
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            # Returns the output terminal's current dimensions for both live displays.
            # Example: the software build view uses fewer rows on a short terminal.
            def self.outputTerminalSize : Tuple(Int32, Int32)
                return Terminal.terminalSize
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            # Keeps a heading when it fits beside the waiting text or final status.
            # Example: a narrow terminal displays the waiting text by itself.
            private def self.calculationPrefix(title : String, width : Int32, minimumTextWidth : Int32) : String
                if width >= title.size + minimumTextWidth
                    return title
                end

                return ""
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            # Fits the ASCII status text to the space available before adding colour.
            # Example: a 12-character limit displays a shortened waiting message.
            private def self.fitCalculationText(text : String, width : Int32) : String
                if Terminal.displayWidth(text: text) <= width
                    return text
                end

                return Terminal.fit(text: text, width: width)
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            def self.taskBuildError(error : String, path : String)
                reason = error.lines.find { |line| line.includes?("Error:") } || error.lines.find { |line| !line.strip.empty? }
                self.error(reason.try { |line| line.strip.lchop("Error: ").strip[0, 280] } || "Cannot compile #{path}.", nil, title: "Task compilation failed")
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            # Prints the reason why an install plan was rejected.
            # Example: the plan requests two mutually exclusive providers.
            def self.packageChoiceConflict(conflict : String)
                error(conflict, nil, title: "Dependency conflict")
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            # Prints compiler diagnostics from a successful task build.
            # Example: a warning stays visible even though installation continues.
            def self.compilerDiagnostics(diagnostics : String)
                STDERR.print(diagnostics)
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

        end

        class KernelCalculationOutput

            module Default

                Title = "Kernel dependency resolution: "
                AnimationText = "Checking kernel support"
                ElapsedLabel = "Elapsed time: "
                ElapsedFormat = "%d:%02d:%02d"
                SymbolLabel = "Symbol in resolution process: "
                SymbolName = "CONFIG_%s"
                NoSymbol = "None"
                PhaseLabel = "Phase: "
                AttemptLabel = "Current attempt: "
                CandidateLabel = "Candidate configurations checked: "
                CandidateAttempt = "Validating configuration with Linux"
                SettingAttempt = "Testing "
                SettingFormat = "CONFIG_%s=%s"
                CandidateCheckedEvent = "kernel-calculation-candidate-checked"
                NativeCheck = "Checking Linux Kconfig"
                PrerequisiteSearch = "Resolving prerequisites"
                HideCursor = "\e[?25l"
                ShowCursor = "\e[?25h"
                ClearLine = "\e[2K"
                MoveUp = "\e[%dA"

                SoftwareDisplayName = "Software dependency display"
                FrameInterval = 50.milliseconds
                SymbolInterval = 250.milliseconds
                StartEvent = "kernel-calculation-start"
                EndEvent = "kernel-calculation-end"
                SymbolEvent = "kernel-calculation-symbol:"

            end

            class_property activeTerminalDisplay : KernelCalculationOutput?

            # Clears the terminal display without waiting on its animation fiber.
            def self.interruptActive
                display = @@activeTerminalDisplay

                if display
                    display.interrupt
                end
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            # Starts the progress line in the process that owns the terminal.
            # Example: a generated install task sends events to its parent instead of drawing in the pane.
            def initialize(@forwarded : Bool = !InstallationOutput.taskToken.nil?, @terminal : Bool = Terminal.supportsAnimation,
                           @independent : Bool = false)
                @started = Time.instant
                @lastSymbol = @started - Default::SymbolInterval
                @symbol = ""
                @value = ""
                @checkedCandidates = 0_u64
                @frame = 0
                @interrupted = false
                @detailsRows = 0
                @displayedDetails = Array(String).new
                @detailDimensions = {0, 0}
                @animationStarted = false
                @stop = Channel(Nil).new
                @stopped = Channel(Nil).new

                ISM::Error.guard do
                    if @forwarded
                        InstallationOutput.signalTaskNotification(event: Default::StartEvent)
                    elsif @terminal
                        KernelCalculationOutput.activeTerminalDisplay = self

                        begin
                            draw
                            # A software planner can block its scheduler while joining provider workers.
                            if @independent
                                Fiber::ExecutionContext::Isolated.new(Default::SoftwareDisplayName) do
                                    animate
                                end
                            else
                                spawn animate
                            end

                            @animationStarted = true
                        rescue exception
                            interrupt
                            raise exception
                        end
                    else
                        STDOUT.puts("#{calculationTitle}#{animationText}")
                    end
                end
            end

            # Keeps the latest symbol and limits event traffic from the recursive search.
            # Example: an empty symbol switches back to elapsed time while Linux checks a candidate.
            def update(symbol : String, value : String = "")
                now = Time.instant

                if !symbol.empty? && now - @lastSymbol < Default::SymbolInterval
                    return
                end

                @lastSymbol = now
                @symbol = symbol
                @value = value

                if @forwarded
                    InstallationOutput.signalTaskNotification(event: "#{Default::SymbolEvent}#{symbol}=#{value}")
                elsif @terminal
                    Fiber.yield
                end
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            # Records a completed Linux check in the process that owns the display.
            def candidateChecked
                if @forwarded
                    InstallationOutput.signalTaskNotification(event: Default::CandidateCheckedEvent)
                else
                    @checkedCandidates += 1
                end
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            # Accepts a trial setting from the generated task.
            # Example: FB=y displays CONFIG_FB=y as the current trial.
            def displayAttempt(attempt : String)
                @symbol, @value = attempt.split('=', 2)
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            # Draws the animation above a separate set of labelled details.
            private def draw
                STDOUT.print(Default::HideCursor)
                refreshDetails
                Notification.calculationProgress(title: calculationTitle, text: animationText, frame: @frame)
                @frame += 1
            rescue exception
                restoreCursor
                raise exception
            end

            # Rewrites only changed details and erases the unused end after writing their new values.
            # Example: elapsed time can tick without clearing the current symbol or phase.
            private def refreshDetails
                dimensions = Notification.outputTerminalSize
                columns, height = dimensions
                visible = Math.max(0, height - 1)
                width = Math.max(0, columns - 1)
                details = renderedDetails(visible: visible, width: width)

                resized = dimensions != @detailDimensions

                if !resized && details == @displayedDetails
                    return
                end

                if !resized && details.size < @displayedDetails.size
                    details += Array.new(@displayedDetails.size - details.size, "")
                end

                details.each_with_index do |line, index|
                    STDOUT.print("\r\n")

                    if resized || line != @displayedDetails[index]?
                        STDOUT.print("#{line}\e[K")
                    end
                end

                moveAboveDetails(rows: details.size)
                @displayedDetails = details
                @detailsRows = details.size
                @detailDimensions = dimensions
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            # Format a frame before writing to the terminal so the planner never waits on terminal I/O.
            protected def renderedDetails(visible : Int32, width : Int32) : Array(String)
                return detailLines.first(visible).map do |label, lead, value, colour|
                    renderDetail(label: label, lead: lead, value: value, colour: colour, width: width)
                end
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            # Fits a labelled detail to the terminal before applying foreground colours.
            protected def renderDetail(label : String, lead : String, value : String, colour : ISM::Core::Colour::Value, width : Int32) : String
                leadWidth = Math.max(0, width - label.size)
                valueWidth = Math.max(0, leadWidth - lead.size)
                return "#{label[0, width].colorize(Colour::Default::White)}#{lead[0, leadWidth].colorize(Colour::Default::Amber)}#{Terminal.fit(text: value, width: valueWidth).colorize(colour)}"
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            # Provides the heading above the shared animated detail display.
            protected def calculationTitle : String
                return Default::Title
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            protected def animationText : String
                Default::AnimationText
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            # Formats elapsed wall time for each dependency display.
            protected def elapsedTime : String
                seconds = (Time.instant - @started).total_seconds.to_i64
                return Default::ElapsedFormat % {seconds // 3600, seconds // 60 % 60, seconds % 60}
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            # Returns each label, optional lead-in and value so clipping happens before adding terminal escapes.
            # Example: a native check displays None in grey.
            protected def detailLines : Array(Tuple(String, String, String, ISM::Core::Colour::Value))
                elapsed = elapsedTime
                symbol = Default::NoSymbol
                symbolColour = Colour::Default::DarkGray
                phase = Default::NativeCheck
                attemptLead = ""
                attemptValue = Default::CandidateAttempt
                attemptColour = Colour::Default::Green

                unless @symbol.empty?
                    symbol = Default::SymbolName % {@symbol}
                    symbolColour = Colour::Default::Red
                    phase = Default::PrerequisiteSearch
                    attemptLead = Default::SettingAttempt
                    attemptValue = Default::SettingFormat % {@symbol, @value}
                    attemptColour = Colour::Default::Red
                end

                return [{Default::ElapsedLabel, "", elapsed, Colour::Default::Amber},
                        {Default::SymbolLabel, "", symbol, symbolColour},
                        {Default::PhaseLabel, "", phase, Colour::Default::Green},
                        {Default::AttemptLabel, attemptLead, attemptValue, attemptColour},
                        {Default::CandidateLabel, "", @checkedCandidates.to_s, Colour::Default::Purple}] of Tuple(String, String, String, ISM::Core::Colour::Value)
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            # Returns the cursor to the animation row before drawing or clearing it.
            private def moveAboveDetails(rows : Int32)
                if rows > 0
                    STDOUT.print(Default::MoveUp % {rows})
                end

                STDOUT.print("\r")
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            # Clears all calculation rows so the next question starts at the heading.
            private def clear
                STDOUT.print("#{Default::HideCursor}\r#{Default::ClearLine}")
                @detailsRows.times do
                    STDOUT.print("\r\n#{Default::ClearLine}")
                end

                moveAboveDetails(rows: @detailsRows)
                STDOUT.flush
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            # Wake the renderer and wait for its last write before restoring the cursor.
            private def stopAnimation
                if @animationStarted
                    @stop.close
                    @stopped.receive?
                    @animationStarted = false
                end
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            # Give an interactive prompt exclusive access to the terminal.
            def duringPrompt(&)
                unless @terminal && @independent && !@interrupted
                    return yield
                end
                stopAnimation
                clear
                restoreCursor
                answer = yield

                unless @interrupted
                    @displayedDetails.clear
                    @stop = Channel(Nil).new
                    @stopped = Channel(Nil).new
                    draw
                    Fiber::ExecutionContext::Isolated.new(Default::SoftwareDisplayName) { animate }
                    @animationStarted = true
                end
                answer
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            # Restores the display immediately during process shutdown.
            def interrupt
                if @terminal && !@interrupted
                    if @independent
                        stopAnimation
                    end

                    @interrupted = true
                    KernelCalculationOutput.activeTerminalDisplay = nil

                    begin
                        clear
                    ensure
                        restoreCursor
                    end
                end
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            # Advance the sweep and clock while the resolver is busy or waiting for workers.
            private def animate
                loop do
                    select
                    when @stop.receive?
                        break
                    when timeout(Default::FrameInterval)
                        if @interrupted
                            break
                        end

                        draw
                    end
                end
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            ensure
                @stopped.close
            end

            # Stops the sweep before the next question or diagnostic is printed.
            def finish
                if @forwarded
                    InstallationOutput.signalTaskNotification(event: Default::EndEvent)
                elsif @terminal && !@interrupted
                    stopAnimation
                    @interrupted = true
                    KernelCalculationOutput.activeTerminalDisplay = nil

                    begin
                        clear
                    ensure
                        restoreCursor
                    end
                end
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            # Restores the real cursor after the kernel display stops owning the terminal.
            private def restoreCursor
                STDOUT.print(Default::ShowCursor)
                STDOUT.flush
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

        end

        class SoftwareCalculationOutput < KernelCalculationOutput

            module Default

                Title = "Software dependency resolution: "
                PhaseLabel = "Phase: "
                SoftwareLabel = "Current software: "
                CheckedLabel = "%s checked: "
                PendingLabel = "Pending dependency requests: "
                PlanLabel = "%s in the plan: "
                TreesLabel = "Dependency trees remaining: "
                TreesBuiltLabel = "Dependency trees complete: "
                SecurityPhase = "Checking security requirements"
                DetectedLabel = "Vulnerabilities detected: "
                CorrectedLabel = "Corrections planned: "
                Discovering = "Discovering dependencies"
                Checking = "Checking installed options and conflicts"
                Libraries = "Checking shared library dependencies"
                Building = "Building dependency trees"
                Ordering = "Checking and ordering the installation plan"
                PassFormat = " (%s)"
                NoSoftware = "None"
                YieldInterval = 50.milliseconds

            end

            @displayLock = Thread::Mutex.new

            # Opens the same live display used for kernel calculations in install and update planning.
            def initialize(initialRequests : Int32, @terminalOutput : Bool = Terminal.supportsAnimation)
                @detected = 0
                @corrected = 0
                @checked = Set(String).new
                @currentPort = ""
                @current = ""
                @currentPass = ""
                @phase = Default::Discovering
                @pending = initialRequests
                @planned = 0
                @treesBuilt = 0
                @pendingLabel = Default::PendingLabel
                @lastYield = Time.instant
                super(forwarded: false, terminal: @terminalOutput, independent: true)
            end

            # Read one consistent set of counters, labels and colours for the whole frame.
            protected def renderedDetails(visible : Int32, width : Int32) : Array(String)
                @displayLock.synchronize do
                    super(visible: visible, width: width)
                end
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            # Publish each phase and its matching software together, including a new planning pass.
            def request(port : String, software : String, pass : String, pending : Int32, planned : Int32,
                        phase : String = Default::Discovering)
                @displayLock.synchronize do
                    @phase = phase

                    if phase == Default::Building || phase == Default::Ordering
                        @pendingLabel = Default::TreesLabel
                    else
                        @pendingLabel = Default::PendingLabel
                    end
                    @currentPort = port
                    @current = software
                    @currentPass = pass
                    @pending = pending
                    @planned = planned
                end

                tick
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            # Count a software version once even when several parents request it.
            def checked(key : String)
                @displayLock.synchronize do
                    @checked.add(key)
                end
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            # Keep discovery counters visible during conflict checks.
            def checkConflicts(planned : Int32)
                request(port: "", software: "", pass: "", pending: 0, planned: planned, phase: Default::Checking)
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            # Identify time spent reading installed ELF dependencies before planning rebuilds.
            def checkLibraries(planned : Int32)
                request(port: "", software: "", pass: "", pending: 0, planned: planned, phase: Default::Libraries)
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            # Track how many planned entries still need dependency trees.
            def buildTree(software : Software::Information, remaining : Int32, planned : Int32)
                request(port: software.port, software: software.name, pass: software.getEnabledPass,
                        pending: remaining, planned: planned, phase: Default::Building)
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            # Check advisories outside the display lock so file reads cannot pause the animation.
            def securityCheck(plan : Array(Software::Information), review : Security::Assessment)
                @displayLock.synchronize do
                    @detected = 0
                    @corrected = 0
                end

                plan.each do |software|
                    request(port: software.port, software: software.name, pass: software.getEnabledPass,
                            pending: 0, planned: plan.size, phase: Default::SecurityPhase)

                    review.relevant(software: software).each do |entry|
                        corrected = review.corrected(software: software, advisory: entry, installed: false)

                        @displayLock.synchronize do
                            @detected += 1
                            if corrected
                                @corrected += 1
                            end
                        end
                    end
                end
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            # Count completed plan entries after their trees have been checked.
            def treeBuilt
                @displayLock.synchronize do
                    @treesBuilt += 1
                end
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            # Clear the current software while ordering the final plan.
            def orderPlan(planned : Int32)
                request(port: "", software: "", pass: "", pending: 0, planned: planned, phase: Default::Ordering)
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            # Continue servicing the main fibre's signal handlers during CPU-heavy loops.
            def tick
                if @terminalOutput
                    now = Time.instant

                    if now - @lastYield >= Default::YieldInterval
                        @lastYield = now
                        Fiber.yield
                    end
                end
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            protected def calculationTitle : String
                return Default::Title
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            protected def animationText : String
                CommandLine::Default::CalculationWaitingText
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            # Uses the same port, software and active-option colours as the installation list.
            protected def renderDetail(label : String, lead : String, value : String, colour : ISM::Core::Colour::Value, width : Int32) : String
                if label != Default::SoftwareLabel || @current.empty?
                    return super(label: label, lead: lead, value: value, colour: colour, width: width)
                end

                port = ISM::Port.displayName(name: @currentPort)
                portColour = Colour::Default::Red

                if port.starts_with?(ISM::Port::Default::LocalPrefix)
                    portColour = Colour::Default::PortName
                end

                parts = [{label, Colour::Default::White},
                         {port, portColour},
                         {":", Colour::Default::White},
                         {@current, Colour::Default::Green}] of Tuple(String, ISM::Core::Colour::Value)

                unless @currentPass.empty?
                    parts << {Default::PassFormat % {@currentPass}, Colour::Default::Yellow}
                end

                remaining = width

                return String.build do |output|
                    parts.each do |text, partColour|
                        clipped = Terminal.fit(text: text, width: remaining)
                        output << clipped.colorize(partColour)
                        remaining -= Terminal.displayWidth(text: clipped)
                    end
                end
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            # Reports discovered work without treating it as a known total.
            protected def detailLines : Array(Tuple(String, String, String, ISM::Core::Colour::Value))
                current = @current
                colour = Colour::Default::Green

                if current.empty?
                    current = Default::NoSoftware
                    colour = Colour::Default::DarkGray
                end

                checkedLabel = Default::CheckedLabel % {Notification.softwareCountNoun(count: @checked.size).capitalize}
                planLabel = Default::PlanLabel % {Notification.softwareCountNoun(count: @planned).capitalize}
                lines = [{KernelCalculationOutput::Default::ElapsedLabel, "", elapsedTime, Colour::Default::Amber},
                        {Default::PhaseLabel, "", @phase, Colour::Default::Blue},
                        {Default::SoftwareLabel, "", current, colour},
                        {checkedLabel, "", @checked.size.to_s, Colour::Default::Green}] of Tuple(String, String, String, ISM::Core::Colour::Value)

                if @detected > 0
                    lines << {Default::DetectedLabel, "", @detected.to_s, Colour::Default::SoftRed}
                    lines << {Default::CorrectedLabel, "", @corrected.to_s, Colour::Default::Green}
                end

                pending = {@pendingLabel, "", @pending.to_s, Colour::Default::SoftRed}
                plan = {planLabel, "", @planned.to_s, Colour::Default::Green}

                if @pendingLabel == Default::TreesLabel
                    lines << plan
                    lines << {Default::TreesBuiltLabel, "", @treesBuilt.to_s, Colour::Default::Green}
                    lines << pending
                else
                    lines << pending
                    lines << plan
                end

                return lines
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

        end

        class InstallationOutput

            module Default

                InterruptedInstallationLog = "Installation stopped before completion."
                InterruptedInstallationSignalLog = "Installation interrupted by SIG%s."
                BuildLogPathPrefix = "Build log: %s"
                UnexpectedInstallationEntryMessage = "The installation task reported more software entries than planned."

                ViewRows = 10
                ViewSideMargin = 1
                RefreshInterval = 100.milliseconds
                ClosingFrameInterval = 35.milliseconds
                PreviewBytes = 4096
                ReadSize = 32 * 1024
                EventLimit = 384
                LocalPatchEvent = "applied-local-patch:"
                TracePart = "trace-part:"
                TraceEnd = "trace-end"
                ReportEnd = "report-end"
                TraceChunkSize = 128
                InstallerCommandStartEvent = "installer-command-output"
                InstallerCommandEndEvent = "end-installer-command-output"
                InstallerCommandFailureEvent = "installer-command-output-failure"
                KernelExploreEvent = "kernel-explore"
                KernelImageEvent = "kernel-image-recovery"
                KernelSourceEvent = "kernel-source-recovery"
                KernelDefaultsEvent = "kernel-defaults-recovery"
                KernelApplyEvent = "kernel-apply"
                KernelReplaceEvent = "kernel-replace"
                KernelEditEvent = "kernel-edit"
                KernelReplacementEvent = "kernel-replacement"
                KernelReplacementNumberEvent = "kernel-replacement-number"
                KernelSymbolsStartEvent = "kernel-symbols-start"
                KernelSymbolEventPrefix = "kernel-symbol:"
                KernelNoInputReply = "-"
                KernelAcceptedReply = "yes"
                KernelDeclinedReply = "no"
                EventStart = '\u001e'
                EventEnd = '\u001f'
                TerminalEscapePattern = /\e\[[0-?]*[ -\/]*[@-~]|\e\][^\a\e]*(?:\a|\e\\)/
                NonAsciiPattern = /[^\x00-\x7f]/
                ControlPattern = /[[:cntrl:]\x{2028}\x{2029}]/

            end

            property failureReminder : Proc(Int32, Array(String), String)?
            @localPatches = Array(String).new

            # Streams an installation into per-software logs and a bounded terminal view.
            # Example: each build adds its latest ten lines to the view while retaining the full log.
            def initialize(@token : String, @logPaths : Array(String), @terminal : Bool = Terminal.supportsAnimation,
                           @traceReport : Proc(Array(String), String, Bool, String)? = nil)
                @index = -1
                @log = nil
                @showingStageOutput = false
                @installerCommandOwnsPane = false
                @rowsDrawn = 0
                @lastDraw = nil
                @viewSize = {0, 0}
                @stageViewDirty = false
                @recentLines = Deque(String).new
                @event = nil
                @partialLine = ""
                @firstStageLine = false
                @showingNotification = false
                @kernelSymbols = Array(String).new
            end

            @log : File?
            @lastDraw : Time::Instant?
            @event : String?
            @kernelCalculation : KernelCalculationOutput?

            class_property taskToken : String? = nil

            @plainOutput = Terminal::OutputFilter.new
            @logOutput = Terminal::OutputFilter.new(preserveStyles: true)
            @traceData = IO::Memory.new
            @loggingReport = false

            # Send source frames separately from command output, even for long paths.
            # Example: a newline in an exception cannot become a new stack frame.
            def self.sendTaskTrace(frames : Array(String), reason : String, command : Bool = false)
                token = @@taskToken

                if token.nil?
                    return
                end

                data = ([command.to_s, frames.size.to_s] + frames + [reason]).join("\n").to_slice
                offset = 0

                while offset < data.size
                    length = Math.min(Default::TraceChunkSize, data.size - offset)
                    signal(token: token, event: "#{Default::TracePart}#{data[offset, length].hexstring}")
                    offset += length
                end

                signal(token: token, event: Default::TraceEnd)
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            # Leave the complete original report in the live log when a location was found.
            # Use a concise fallback when no source location can be mapped.
            private def displayTaskTrace
                report = @traceReport
                fields = String.new(@traceData.to_s.hexbytes).split('\n')
                boundary = fields[1].to_i + 2
                frames = fields[2...boundary]
                reason = fields[boundary..].join("\n")
                writeSoftwareLog("\n#{reason}\n#{frames.join("\n")}\n")
                summary = reason.lines.find { |line| !line.strip.empty? } || "The generated task stopped unexpectedly."
                summary = summary.strip[0, 280]
                message = report.try(&.call(frames, summary, fields.first == "true")).to_s

                if message.empty?
                    title = Notification.errorHeading("Installation task failed", installation: true)
                    message = "\n#{title}\n\nReason: #{summary.colorize(Colour::Default::ErrorDetails)}\n"
                end
                finishStageOutput(keepPane: true)
                writeOutput(text: message)
                @loggingReport = true
            rescue exception
                @loggingReport = false
            ensure
                @traceData = IO::Memory.new
            end

            # Marks a task notification only when a generated installation task is running.
            # Example: ordinary ISM commands print without adding any stream markers.
            def self.signalTaskNotification(event : String)
                token = @@taskToken

                if token
                    signal(token: token, event: event)
                end
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            # Sends a task event through the captured output stream.
            # Example: stage-output opens the pane before configure starts writing.
            def self.signal(token : String, event : String)
                STDOUT.print "#{Default::EventStart}ISM-#{token}:#{event}#{Default::EventEnd}"
                STDOUT.flush
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            # Sends completion names to the parent without writing them to the terminal or log.
            def self.sendKernelSymbols(token : String, symbols : Array(String))
                signal(token: token, event: Default::KernelSymbolsStartEvent)
                events = String.build do |output|
                    symbols.each do |symbol|
                        output << Default::EventStart << "ISM-" << token << ":" << Default::KernelSymbolEventPrefix << symbol << Default::EventEnd
                    end
                end
                STDOUT.print(events)
                STDOUT.flush
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            # Routes task events, logs and terminal output in the order the task sends them.
            # Example: a software event switches to that software's existing log filename.
            def readTask(input : IO, replies : IO? = nil)
                buffer = Bytes.new(Default::ReadSize)

                if @terminal && input.is_a?(IO::FileDescriptor)
                    input.read_timeout = Default::RefreshInterval
                end

                loop do
                    begin
                        size = input.read(buffer)
                    rescue IO::TimeoutError
                        refreshStageView
                        next
                    end

                    if size == 0
                        break
                    end

                    routeChunk(chunk: String.new(buffer[0, size]), replies: replies)
                    refreshStageView
                end

                event = @event

                if event
                    writeOutput(text: "#{Default::EventStart}#{event}")
                end
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            # Finds task events without delaying ordinary output until a newline.
            # Example: download progress with carriage returns stays live.
            private def routeChunk(chunk : String, replies : IO?)
                offset = 0

                while offset < chunk.bytesize
                    event = @event

                    if event
                        closing = chunk.byte_index(Default::EventEnd, offset)

                        if closing
                            event += chunk.byte_slice(offset, closing - offset)
                            @event = nil

                            if !dispatchEvent(message: event, replies: replies)
                                writeOutput(text: "#{Default::EventStart}#{event}#{Default::EventEnd}")
                            end

                            offset = closing + 1
                        else
                            event += chunk.byte_slice(offset, chunk.bytesize - offset)

                            if event.bytesize > Default::EventLimit
                                writeOutput(text: "#{Default::EventStart}#{event}")
                                @event = nil
                            else
                                @event = event
                            end

                            return
                        end
                    else
                        opening = chunk.byte_index(Default::EventStart, offset)

                        if !opening
                            writeOutput(text: chunk.byte_slice(offset, chunk.bytesize - offset))
                            return
                        end

                        writeOutput(text: chunk.byte_slice(offset, opening - offset))
                        @event = ""
                        offset = opening + 1
                    end
                end
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            # Filter the log independently so the pane receives the original stream.
            # Example: a truncated configure line is retained in full in its log.
            private def writeOutput(text : String)
                writeSoftwareLog(text: text)

                if @loggingReport
                    return
                end

                if @showingStageOutput && @terminal && !@showingNotification
                    text.each_line(chomp: false) do |fragment|
                        remaining = Default::PreviewBytes - @partialLine.bytesize

                        if remaining > 0
                            @partialLine += fragment.byte_slice(0, Math.min(fragment.bytesize, remaining))
                        end

                        if fragment.ends_with?('\n')
                            line = @partialLine.scrub.chomp
                            @partialLine = ""

                            if @firstStageLine && stageHeading?(line: line)
                                STDOUT.puts line
                                STDOUT.flush
                            else
                                recordStageLine(line: line)
                            end

                            @firstStageLine = false
                        end
                    end
                else
                    if @terminal
                        STDOUT.write(text.to_slice)
                    else
                        STDOUT.write(@plainOutput.filter(text: text).to_slice)
                    end
                    STDOUT.flush
                end
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            # Writes received task output and flushes it for readers following the live log.
            # Example: tail -f can read a line while the configure command is still running.
            private def writeSoftwareLog(text : String)
                log = @log

                if log
                    log.write(@logOutput.filter(text: text).to_slice)
                    log.flush
                end
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            property managerOperation : Bool = false

            # Retains the last process lines and flushes the current software log on interruption.
            def interrupt(signal : Signal?)
                message = Default::InterruptedInstallationLog

                if signal
                    message = Default::InterruptedInstallationSignalLog % {signal}
                end

                unless @managerOperation
                    writeSoftwareLog(text: "\n#{message}\n")
                end
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            ensure
                calculation = @kernelCalculation

                if calculation
                    calculation.interrupt
                    @kernelCalculation = nil
                end

                finish(success: false)
            end

            # Restores the terminal and closes the log even if the task stops halfway.
            # Example: an abrupt build failure leaves the last lines shaded above the log path.
            def finish(success : Bool)
                finishKernelCalculation
                finishStageOutput(keepPane: !success)

                if !success && !@managerOperation
                    logPath = @logPaths[@index]?

                    if @index >= 0 && logPath
                        STDOUT.puts
                        if reminder = @failureReminder
                            message = reminder.call(@index, @localPatches)

                            unless message.empty?
                                writeSoftwareLog(message)
                                STDOUT.print(@terminal ? message : @plainOutput.filter(message))
                            end
                        end
                        path = @terminal ? logPath.colorize(ISM::Core::Colour::Default::Green).to_s : logPath
                        STDOUT.puts (Default::BuildLogPathPrefix % {path})
                    end
                end
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            ensure
                closeLog
                STDOUT.flush
            end

            # Handles only events belonging to the current generated task.
            # Example: ordinary compiler output containing escape sequences stays in the log.
            private def dispatchEvent(message : String, replies : IO?) : Bool
                prefix = "ISM-#{@token}:"

                if !message.starts_with?(prefix)
                    return false
                end

                event = message[prefix.size..]

                case event
                when .starts_with?(Default::LocalPatchEvent)
                    @localPatches << event.lchop(Default::LocalPatchEvent)
                when .starts_with?(Default::TracePart)
                    @traceData << event.lchop(Default::TracePart)
                when Default::TraceEnd
                    displayTaskTrace
                when Default::ReportEnd
                    @loggingReport = false
                when "software"
                    startSoftware
                when "packages-complete"
                    finishStageOutput
                    closeLog
                when "stage-output"
                    @showingStageOutput = true
                    @firstStageLine = true
                when "end-stage-output"
                    finishStageOutput(animate: true)
                when Default::InstallerCommandStartEvent
                    startInstallerCommandOutput
                when Default::InstallerCommandEndEvent
                    finishInstallerCommandOutput(success: true)
                when Default::InstallerCommandFailureEvent
                    finishInstallerCommandOutput(success: false)
                when "notification"
                    pauseStageView
                when "end-notification"
                    @showingNotification = false
                when "stage-failure"
                    finishStageOutput(keepPane: true)
                when KernelCalculationOutput::Default::StartEvent
                    finishKernelCalculation
                    pauseStageView
                    @kernelCalculation = KernelCalculationOutput.new(forwarded: false, terminal: @terminal)
                when KernelCalculationOutput::Default::EndEvent
                    finishKernelCalculation
                when KernelCalculationOutput::Default::CandidateCheckedEvent
                    @kernelCalculation.try do |calculation|
                        calculation.candidateChecked
                    end
                when .starts_with?(KernelCalculationOutput::Default::SymbolEvent)
                    @kernelCalculation.try do |calculation|
                        calculation.displayAttempt(attempt: event.lchop(KernelCalculationOutput::Default::SymbolEvent))
                    end
                when Default::KernelExploreEvent
                    replyToKernelQuestion(question: Notification::Default::KernelExploreQuestion, replies: replies)
                when Default::KernelImageEvent
                    replyToKernelQuestion(question: Notification::Default::KernelImageQuestion, replies: replies)
                when Default::KernelSourceEvent
                    replyToKernelQuestion(question: Notification::Default::KernelSourceQuestion, replies: replies)
                when Default::KernelDefaultsEvent
                    replyToKernelQuestion(question: Notification::Default::KernelDefaultsQuestion, replies: replies)
                when Default::KernelApplyEvent
                    replyToKernelQuestion(question: Notification::Default::KernelApplyQuestion, replies: replies)
                when Default::KernelReplaceEvent
                    replyToKernelQuestion(question: Notification::Default::KernelReplaceQuestion, replies: replies)
                when Default::KernelSymbolsStartEvent
                    @kernelSymbols.clear
                when .starts_with?(Default::KernelSymbolEventPrefix)
                    @kernelSymbols << event.lchop(Default::KernelSymbolEventPrefix)
                when Default::KernelEditEvent
                    replyToKernelSymbolPrompt(replies: replies, replacement: false)
                when Default::KernelReplacementEvent
                    replyToKernelSymbolPrompt(replies: replies, replacement: true)
                when Default::KernelReplacementNumberEvent
                    replyToKernelReplacementNumber(replies: replies)
                when "report"
                    title = Notification::Default::InstallationDetailsText
                    writeSoftwareLog(text: "\n#{title}\n")
                    STDOUT.puts
                    Notification.installationBand(text: title, terminal: @terminal)
                else
                    return false
                end

                return true
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            # Clears the separate calculation line before restoring the installation pane.
            private def finishKernelCalculation
                calculation = @kernelCalculation

                if calculation
                    calculation.finish
                    @kernelCalculation = nil
                    @showingNotification = false
                end
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            # Asks in the parent terminal and sends only a yes/no reply to the task.
            private def replyToKernelQuestion(question : String, replies : IO?)
                if !replies
                    return
                end

                pauseStageView
                accepted = Notification.kernelResolutionAgreement(question: question, terminal: Terminal.isInteractive && STDIN.tty?)
                replies.puts(accepted ? Default::KernelAcceptedReply : Default::KernelDeclinedReply)
                replies.flush
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            ensure
                @showingNotification = false
            end

            # Reads symbol input on the parent terminal while the generated task waits.
            private def replyToKernelSymbolPrompt(replies : IO?, replacement : Bool)
                if !replies
                    return
                end

                pauseStageView
                answer : String? = nil
                if Terminal.isInteractive && STDIN.tty?
                    if replacement
                        answer = Notification.readKernelSymbol(prompt: Notification::Default::KernelReplacementPrompt, symbols: @kernelSymbols)
                    else
                        answer = Notification.readKernelEdit(symbols: @kernelSymbols)
                    end
                end

                replies.puts(answer || Default::KernelNoInputReply)
                replies.flush
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            ensure
                @showingNotification = false
            end

            # Keeps the numbered selection outside the output pane.
            private def replyToKernelReplacementNumber(replies : IO?)
                if !replies
                    return
                end

                pauseStageView
                answer : String? = nil

                if Terminal.isInteractive && STDIN.tty?
                    answer = Notification.readKernelReplacementNumber
                end

                replies.puts(answer || Default::KernelNoInputReply)
                replies.flush
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            ensure
                @showingNotification = false
            end

            # Opens the next log before printing the software's first notification.
            # Example: the second software starts after one blank teal separator row.
            private def startSoftware
                finishStageOutput
                nextIndex = @index + 1
                path = @logPaths[nextIndex]?

                if !path
                    raise IO::Error.new(ISM::Core::InstallationOutput::Default::UnexpectedInstallationEntryMessage)
                end

                closeLog
                @plainOutput = Terminal::OutputFilter.new
                @logOutput = Terminal::OutputFilter.new(preserveStyles: true)
                @log = File.open(path, "w")
                @localPatches.clear
                @index = nextIndex

                if @index > 0
                    Notification.separator(terminal: @terminal)
                end
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            # Closes the current log before another software takes its place.
            # Example: cleanup also closes the final log after the task exits.
            private def closeLog
                log = @log

                if log
                    begin
                        log << @logOutput.finish
                    ensure
                        log.close
                        @log = nil
                    end
                end
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            # Keeps the main stage notification above the shaded output pane.
            # Example: the green Configuring notification stays above the latest configure output.
            private def stageHeading?(line : String) : Bool
                plain = line.gsub(Default::TerminalEscapePattern, "")
                marker = "#{Notification::Default::ProcessNotificationCharacters} "
                return plain.starts_with?("#{marker}#{Notification::Default::ConfigureText}") ||
                       plain.starts_with?("#{marker}#{Notification::Default::BuildText}") ||
                       plain.starts_with?("#{marker}#{Notification::Default::InstallText}")
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            # Retains only the latest lines for display and redraws at most ten times per second.
            # Example: an install with thousands of lines keeps the same view size.
            private def recordStageLine(line : String)
                if @recentLines.size == Default::ViewRows
                    @recentLines.shift
                end

                @recentLines << line
                @stageViewDirty = true
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            # Refreshes the view when output changes or the terminal has resized.
            # Example: an idle compiler still reacts to a resize on the read timeout.
            private def refreshStageView
                if !@terminal || !@showingStageOutput || @showingNotification || @recentLines.empty?
                    return
                end

                now = Time.instant
                lastDraw = @lastDraw

                if lastDraw && now - lastDraw < Default::RefreshInterval
                    return
                end

                size = Notification.outputTerminalSize

                if @stageViewDirty || size != @viewSize
                    columns, height = size
                    drawBuildView(columns: columns, height: height)
                    @viewSize = size
                    @stageViewDirty = false
                end

                @lastDraw = now
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            # Clears the pane temporarily so the next notification is printed permanently.
            # Example: existing compiler lines can redraw below a subprocess notification.
            private def pauseStageView
                @showingNotification = true

                if @rowsDrawn > 0
                    _, height = Notification.outputTerminalSize
                    clearStageView(height: height)
                    @stageViewDirty = true
                end
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            # Draws the latest build lines with equal space on both sides of the pane.
            # Example: an 80-column terminal shows a 78-column pane.
            private def drawBuildView(columns : Int32, height : Int32)
                if !@terminal
                    return
                end

                clearStageView(height: height)
                rowCount = Math.min(Default::ViewRows, Math.max(height - 3, 0))
                margin = " " * Default::ViewSideMargin
                width = columns - Default::ViewSideMargin * 2

                if rowCount == 0 || width <= 0
                    return
                end

                rows = @recentLines.to_a.last(rowCount)

                if rows.empty?
                    return
                end

                STDOUT.puts
                rows.each do |line|
                    text = formatStageLine(line: line, width: width)
                    paneText = text.colorize(ISM::Core::Colour::Default::White).back(ISM::Core::Colour::Default::BuildOutputBackground)
                    STDOUT.puts "#{margin}#{paneText}"
                end

                @rowsDrawn = rows.size
                STDOUT.flush
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            # Removes exactly the rows occupied by the previous build view.
            # Example: the next installation status is printed where the view began.
            private def clearStageView(height : Int32)
                if @rowsDrawn > 0
                    count = Math.min(@rowsDrawn + 1, Math.max(height - 1, 0))

                    if count > 0
                        STDOUT.print("\r\e[#{count}A\e[J")
                    end
                end

                @rowsDrawn = 0
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            # Makes compiler lines safe to redraw without moving the terminal cursor.
            # Example: tabs become spaces in the view while the original bytes stay in the log.
            private def formatStageLine(line : String, width : Int32) : String
                printable = line.scrub

                if !Terminal.supportsUnicode
                    printable = printable.tr("‘’“”", "''\"\"").gsub(Default::NonAsciiPattern, "?")
                end

                text = printable.gsub(Default::TerminalEscapePattern, "").gsub('\t', "    ").gsub(Default::ControlPattern, "?")
                return Terminal.padded(text: text, width: width)
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            # Closes the shaded pane from the bottom up and leaves the cursor at its first row.
            # Example: ten visible rows disappear in at most 350 milliseconds.
            private def animateStageClose
                loop do
                    _, height = Notification.outputTerminalSize
                    @rowsDrawn = Math.min(@rowsDrawn, Math.max(height - 2, 0))

                    if @rowsDrawn == 0
                        break
                    end

                    STDOUT.print("\r\e[1A\e[2K")
                    STDOUT.flush
                    @rowsDrawn -= 1

                    if @rowsDrawn > 0
                        sleep(Default::ClosingFrameInterval)
                    end
                end

                _, height = Notification.outputTerminalSize

                if height > 1
                    STDOUT.print("\r\e[1A\e[2K")
                    STDOUT.flush
                end
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            # Draws the final lines, including any unfinished line, once outside the live redraw cycle.
            # Example: a command that exits before writing a newline still has its last text displayed.
            private def freezeStageView
                if !@partialLine.empty?
                    recordStageLine(line: @partialLine.scrub)
                end

                columns, height = Notification.outputTerminalSize
                drawBuildView(columns: columns, height: height)
                @rowsDrawn = 0
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            # Gives a helper its own pane only if a lifecycle step is not already displaying one.
            # Example: makeSource inside build keeps using the pane opened by the generated task.
            private def startInstallerCommandOutput
                if @showingStageOutput
                    return
                end

                @showingStageOutput = true
                @installerCommandOwnsPane = true
                @firstStageLine = false
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            # Flushes fast command output before closing a helper-owned pane.
            # Example: a one-line diagnostic stays visible when a command returns a failure.
            private def finishInstallerCommandOutput(success : Bool)
                unless @installerCommandOwnsPane
                    return
                end

                finishStageOutput(animate: success, keepPane: !success)
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            # Draws pending output before closing, including commands that finish within one pipe read.
            private def drawCompletedStageOutput
                if !@terminal || !@showingStageOutput || @showingNotification
                    return
                end

                if !@partialLine.empty?
                    recordStageLine(line: @partialLine.scrub)
                    @partialLine = ""
                end

                if @stageViewDirty && !@recentLines.empty?
                    columns, height = Notification.outputTerminalSize
                    drawBuildView(columns: columns, height: height)
                end
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            # Retires a stage pane, leaving the final shaded lines visible on failure.
            # Example: the error report follows the final pane and is printed on the normal background.
            private def finishStageOutput(animate : Bool = false, keepPane : Bool = false)
                if animate
                    drawCompletedStageOutput
                end

                if keepPane && @terminal && @showingStageOutput
                    freezeStageView
                elsif @rowsDrawn > 0
                    if animate
                        animateStageClose
                    else
                        _, height = Notification.outputTerminalSize
                        clearStageView(height: height)
                    end
                end

                @recentLines.clear
                @partialLine = ""
                @showingStageOutput = false
                @installerCommandOwnsPane = false
                @stageViewDirty = false
                @lastDraw = nil
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

        end

    end

end
