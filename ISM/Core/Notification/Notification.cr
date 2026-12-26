module ISM
    module Core
        module Notification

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
                    return Interface.hint(text: text, colour: colour)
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
                conflict = Interface.conflictReport(message, logPath)

                unless conflict.empty?
                    if InstallationOutput.taskToken
                        printTaskNotification(message: conflict)
                    else
                        STDERR.puts conflict
                    end
                    return
                end

                report = String.build do |text|
                    text << "\n" << errorHeading(title, installation: true) << "\n\n"
                    text << Default::ReasonLabel.colorize(Colour::Default::White) << " "
                    text << colourVersionComparisons(message, Colour::Default::ErrorDetails)
                    if error && !error.to_s.empty? && error.to_s != message
                        text << "\n" << error.to_s.colorize(Colour::Default::ErrorDetails)
                    end
                    if action
                        text << "\n" << "Action: ".colorize(Colour::Default::White) << Interface.hint(text: action)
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
                Display.heading(text: Interface::Default::Kernel)
                Display.field(label: Interface::Default::KernelLabel, value: "#{Ism.mainKernelName} /#{Ism.mainKernelVersion}/", colour: Colour::Default::Green)
                Display.field(label: Interface::Default::Symbol, value: "CONFIG_#{symbol.lchop("CONFIG_")}", colour: Colour::Default::Purple)
                colour = Colour::Default::SoftRed

                if enabled && saved
                    colour = Colour::Default::Green
                end

                Display.field(label: Interface::Default::Selection, value: value || Interface::Default::None, colour: colour)

                if saved && value
                    Interface.field(label: Interface::Default::Status, value: Interface::Default::Pending, colour: Colour::Default::Amber)
                else
                    Interface.field(label: Interface::Default::Status, value: Interface::Default::Failed, colour: Colour::Default::SoftRed)
                end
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
                Panel.title(Default::CleanupHeading)
                puts
                Panel.field(Panel::Default::Status, Default::NoCleaningRequiredMessage, Ink::Green)
                puts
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
                if installationStatuses
                    planList(neededSoftwares, installationStatuses, temporary)
                    return
                end
                Display.heading(text: Interface::Default::Removal)

                neededSoftwares.each do |software|
                    label = software.colouredFullVersionName
                    available = Interface.width - Interface::Default::Remove.size - Interface::Default::Margin.size

                    if Interface.size(text: label) + Interface::Default::ColumnGap <= available
                        puts "  " + Interface.pad(text: label, width: available) + Interface::Default::Remove.colorize(Colour::Default::SoftRed).to_s
                    else
                        CatalogueDisplay.title(software: software)
                        Interface.field(label: Interface::Default::Action, value: Interface::Default::Remove, colour: Colour::Default::SoftRed)
                    end
                end

                puts
                Interface.field(label: Interface::Default::Software, value: neededSoftwares.size, colour: Colour::Default::Amber)
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            # Formats the installation status for a software list entry.
            # Example: :buildingPhase includes the enabled pass number.
            private def self.installationSoftwareStatusText(software : Software::Information, status : Symbol) : String
                case status
                when :codependency
                    "#{Default::RebuildDueOfCodependencyText.colorize(Default::RebuildColour)}"
                when :new
                    "#{Default::NewText.colorize(Ink::DarkGray)}"
                when :downgrade, :update
                    action = Default::UpdateText

                    if status == :downgrade
                        action = Default::DowngradeText
                    end

                    previous = Ism.replacedVersion(software: software)

                    if previous
                        return Default::ReplaceVersionText % {action.colorize(Colour::Default::Yellow), previous.version.colorize(Colour::Default::SoftwareVersion)}
                    end

                    return action.colorize(Colour::Default::Yellow).to_s
                when :additionalVersion
                    "#{Default::AdditionalVersionText.colorize(ISM::Core::Colour::Default::Yellow)}"
                when :buildingPhase
                    "#{Default::BuildingPhaseText.colorize(Ink::White)} #{software.getEnabledPassNumber.colorize(Ink::Amber)}"
                when :optionUpdate
                    "#{Default::OptionUpdateText.colorize(Default::RebuildColour)}"
                when :rebuild
                    "#{Default::RebuildText.colorize(Default::RebuildColour)}"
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
                return "#{yes} / #{no}"
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            def self.printWarningQuestion(question : String)
                title = Colorize.enabled? ? " #{question} ".colorize(Colour::Default::WarningForeground).back(Colour::Default::WarningBackground).to_s : question
                STDOUT.puts
                STDOUT.print("  #{title} #{confirmationChoices} ")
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

                    if incoming.versionRank < previous.versionRank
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

            def self.uninstallationQuestion(softwareNumber : Int32, includesUnneeded : Bool = true)
                if includesUnneeded
                    summaryText = softwareCountSummary(count: softwareNumber, format: Default::UninstallSummaryText)
                    Interface.paragraph(text: summaryText)
                end

                printQuestion(question: Default::UninstallQuestion, highlight: true)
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
                    Interface.field(label: Interface::Default::Key, value: number, colour: Colour::Default::Amber)
                end

                Display.field(label: Interface::Default::Author, value: entry.author, colour: Colour::Default::Green)
                Display.field(label: Interface::Default::Email, value: entry.email, colour: Colour::Default::White)
                Display.field(label: Interface::Default::KeyUrl, value: entry.url, colour: Colour::Default::Purple)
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
                failures = error.lines.select { |line| line.includes?(Interface::Default::ErrorPrefix) }

                reason = failures.last? || error
                self.error(Interface.summary(reason.strip.lchop(Interface::Default::ErrorPrefix), Interface::Default::CompileFailure % path), nil, title: Interface::Default::CompileTitle)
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
    end
end
