module ISM

    module Error

        module Default

            Title = "Internal error"
            InstallerTitle = "Installer failure"
            Help = "#{CommandLine::Default::Name.capitalize} reported this error because the script could not run a system command successfully. Either the script or the command may need to be fixed."
            SystemCommandFailure = "The following system command failed to run: "
            CommandStatus = "%s returned status %s"
            None = "(none)"

        end

        def self.softwareLoadFailure(software : String, path : String, exception : Exception) : NoReturn
            if Core::InstallationOutput.taskToken
                show(className: "ISM::CommandLine", functionName: "loadSoftware",
                     errorTitle: "Software database error", error: "Cannot load #{software} from #{path}",
                     exception: exception)
            end

            details = exception.message.to_s.lines
            reason = details.first?.to_s.strip
            if reason.starts_with?("Line ") && details.size > 1
                details.skip(1).each do |detail|
                    next if detail.starts_with?("File:") || detail.strip.empty?
                    reason = "#{reason} — #{detail.strip}"
                end
            end
            reason = exception.class.name if reason.empty?
            Ism.clearInterruptedProgress
            STDERR.puts "\n#{Core::Notification.errorHeading("Software database error")}"
            STDERR.puts "Software: #{software.gsub(/[[:cntrl:]]/, " ").colorize(Core::Colour::Default::Red)}"
            STDERR.puts "File: #{path.gsub(/[[:cntrl:]]/, " ")}"
            STDERR.puts "Reason: #{reason.gsub(/[[:cntrl:]]/, " ")[0, 240]}\n"
            Ism.exitProgram(code: Core::ExitCode::ExecutionFailure)
        end

        def self.show(  className : String,
                        functionName : String,
                        errorTitle : String,
                        error : String,
                        exception = Exception.new,
                        information = String.new,
                        errorCode : Int32 = ISM::Core::ExitCode::ExecutionFailure,
                        kernelSymbols = false,
                        failedProcess : Process::Status? = nil)

            if exception.is_a?(Software::ComponentCondition::Failure) && !Core::InstallationOutput.taskToken
                Ism.clearInterruptedProgress
                STDERR.puts Core::Notification.errorHeading("Component condition")
                STDERR.puts exception.message.to_s.gsub(/[[:cntrl:]]/, " ")
                Ism.exitProgram(code: exception.code)
            end

            fullLog = "#{exception.message}\n#{exception.backtrace? ? exception.backtrace.join("\n") : ""}"

            if failedProcess
                fullLog = "#{Default::CommandStatus % {functionName, failedProcess}}\n#{fullLog}"
            end

            title = className == "Software" ? Default::InstallerTitle : Default::Title

            errorText = ("#{fullLog}".empty? ? "#{Default::None.colorize(ISM::Core::Colour::Default::Red)}" : "\n#{Core::Notification.colourReasonLabels(text: fullLog, textColour: ISM::Core::Colour::Default::Red)}")
            help = "#{Default::Help.colorize(ISM::Core::Colour::Default::Red)}"

            errorReport = <<-REPORT
            #{Core::Notification.errorHeading(title, installation: className == "Software")}

            Class: #{className.colorize(ISM::Core::Colour::Default::Red)}
            Function: #{functionName.colorize(ISM::Core::Colour::Default::Red)}

            #{errorTitle}:
            #{Core::Notification.colourReasonLabels(text: error, textColour: ISM::Core::Colour::Default::Red)}

            Exception: #{errorText}

            Exit code: #{errorCode.colorize(ISM::Core::Colour::Default::Red)}

            #{help.colorize(ISM::Core::Colour::Default::Red)}
            REPORT

            if kernelSymbols
                errorReport = Core::Notification.colourKernelSymbols(text: errorReport)
            end

            Ism.clearInterruptedProgress
            Core::InstallationOutput.signalTaskNotification(event: "stage-failure")
            if Core::InstallationOutput.taskToken
                frames = exception.backtrace? || caller
                reason = exception.message || error
                if failedProcess
                    reason = "#{error} (#{Default::CommandStatus % {functionName, failedProcess}})"
                end

                Core::InstallationOutput.sendTaskTrace(frames: frames, reason: reason, command: !failedProcess.nil?)
            end

            puts "\n#{errorReport}\n"
            Core::InstallationOutput.signalTaskNotification(event: Core::InstallationOutput::Default::ReportEnd)

            Ism.exitProgram(code: errorCode)

        end

    end

end
