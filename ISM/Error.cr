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

        def self.show(  className : String,
                        functionName : String,
                        errorTitle : String,
                        error : String,
                        exception = Exception.new,
                        information = String.new,
                        errorCode : Int32 = ISM::Core::ExitCode::ExecutionFailure,
                        kernelSymbols = false,
                        failedProcess : Process::Status? = nil)

            fullLog = "#{exception.message}\n#{exception.backtrace? ? exception.backtrace.join("\n") : ""}"

            if failedProcess
                fullLog = "#{Default::CommandStatus % {functionName, failedProcess}}\n#{fullLog}"
            end

            title = (className == "Software" ? Default::InstallerTitle.colorize(ISM::Core::Colour::Default::Red) : Default::Title.colorize(ISM::Core::Colour::Default::Red))

            errorText = ("#{fullLog}".empty? ? "#{Default::None.colorize(ISM::Core::Colour::Default::Red)}" : "\n#{Core::Notification.colourReasonLabels(text: fullLog, textColour: ISM::Core::Colour::Default::Red)}")
            help = "#{Default::Help.colorize(ISM::Core::Colour::Default::Red)}"

            errorReport = <<-REPORT
            [ #{title} ]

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
