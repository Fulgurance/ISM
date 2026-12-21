module ISM

    module Error

        module Default

            InstallerTitle = "Installer failure"
            SystemCommandFailure = "The following system command failed to run: "
            CommandStatus = "%s returned status %s"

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
            STDERR.puts "\n#{Core::Notification.errorHeading("Software database error", installation: true)}"
            STDERR.puts "Software: #{software.gsub(/[[:cntrl:]]/, " ").colorize(Core::Colour::Default::Red)}"
            STDERR.puts "File: #{path.gsub(/[[:cntrl:]]/, " ")}"
            STDERR.puts "Reason: #{reason.gsub(/[[:cntrl:]]/, " ")[0, 240]}\n"
            Ism.exitProgram(code: Core::ExitCode::ExecutionFailure)
        end

        # A pre-task failure has no package log. Keep its diagnostics in a private file.
        def self.diagnosticLog(report : String) : String?
            directory = File.join(Ism.settings.rootPath, Path::LogsDirectory)
            return unless Dir.exists?(directory)
            File.tempfile("ism-error-", ".log", dir: directory) do |file|
                file.puts report
                file.flush
            end.path
        rescue
            nil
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
                Core::Notification.error(exception.message.to_s.gsub(/[[:cntrl:]]/, " "), nil, title: "Component condition")
                Ism.exitProgram(code: exception.code)
            end

            title = errorTitle
            if className == "Software" || className.starts_with?("ISM::Software ")
                title = Default::InstallerTitle if title == "Execution failure"
            elsif title == "Execution failure"
                title = "ISM operation failed"
            end

            reason = exception.message.presence || error
            if failedProcess
                reason = "#{error} (#{Default::CommandStatus % {functionName, failedProcess}})"
            end
            frames = exception.backtrace? || caller
            Ism.clearInterruptedProgress
            Core::InstallationOutput.signalTaskNotification(event: "stage-failure")
            if Core::InstallationOutput.taskToken
                Core::InstallationOutput.sendTaskTrace(frames: frames, reason: reason, command: !failedProcess.nil?)
            else
                report = <<-REPORT
                #{errorTitle}
                Class: #{className}
                Function: #{functionName}
                #{error}
                #{information}
                #{exception.message}
                #{frames.join("\n")}
                Exit code: #{errorCode}
                REPORT
                logPath = diagnosticLog(report)
            end

            summary = reason.lines.find { |line| !line.strip.empty? } || exception.class.name
            summary = summary.strip.gsub(/[[:cntrl:]]/, " ")
            summary = summary[0, 277] + "..." if summary.size > 280
            summary = Core::Notification.colourKernelSymbols(text: summary) if kernelSymbols
            Core::Notification.error(summary, nil, title: title, logPath: logPath)
            Core::InstallationOutput.signalTaskNotification(event: Core::InstallationOutput::Default::ReportEnd)
            Ism.exitProgram(code: errorCode)

        end

    end

end
