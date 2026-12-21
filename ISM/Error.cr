# Preserve the first ISM frame even when a release build has no debug symbols.
class Exception
    property ismOrigin : String?
end

module ISM

    module Error

        module Default

            module Step

                Setup = "setup"
                Download = "download"
                Check = "check"
                Extract = "extract"
                Patch = "patch"
                Prepare = "prepare"
                Configure = "configure"
                Build = "build"
                PrepareInstallation = "prepareInstallation"
                RecordInstallationInformation = "recordInstallationInformation"
                Install = "install"
                RecordNeededKernelOptions = "recordNeededKernelOptions"
                Clean = "clean"

            end

            ChangeOwnerFailure = "Failed to change the owner of %s to %s:%s"
            CreateSystemDirectoryFailure = "Failed to create system directory %s"
            LoadConfigurationFileFailure = "Failed to load configuration file from %s"
            LoadKernelOptionDatabaseFailure = "Failed to load kernel option database from %s"
            LoadNeededKernelOptionFilesFailure = "Failed to load needed kernel option files from %s"
            LoadSoftwareDatabaseFailure = "Failed to load software database from %s"
            LoadSystemInformationFileFailure = "Failed to load system information file from %s"
            ReadFailure = "Failed to read %s"
            WriteChrootConfigurationFileFailure = "Failed to write chroot configuration file to %s"
            WriteConfigurationFileFailure = "Failed to write configuration file to %s"
            WriteSystemConfigurationFileFailure = "Failed to write system configuration file to %s"
            VerificationRejected = 0
            StepContext = "ISM::Software<|%s|>"
            ExecutionTitle = "Execution failure"
            ExecutionReason = "Failed to execute the function"
            Unexpected = "Unexpected ISM error"
            Unknown = "The program stopped due to an unknown error"
            Main = "Main"
            Origin = "First ISM frame: %s"
            Operation = "ISM operation failed"
            Handler = "Handled at %s:%s"
            InstallerContext = "ISM::Software %s"
            InstallerTitle = "Installer failure"
            SystemCommandFailure = "The following system command failed to run: "
            CommandStatus = "%s returned status %s"

        end

        # Keep the same exception object so typed rescues and cleanup still work.
        macro propagate(failure)
            {{failure}}.ismOrigin ||= {{@def.name.stringify}} + " " + __FILE__ + ":" + __LINE__.to_s
            raise {{failure}}
        end

        # Keep required field assignments outside rescue while guarding fallible initializers.
        macro guard(&block)
            begin
                {{block.body}}
            rescue %failure
                ISM::Error.propagate(%failure)
            end
        end

        # Crystal requires non-nil fields to be assigned outside a method-wide
        # constructor rescue. Cover application and generated task allocation here.
        def self.startup(&)
            yield
        rescue failure
            Core::Notification.error(failure.message || Default::ExecutionReason, nil, title: Default::Unexpected)
            exit Core::ExitCode::ExecutionFailure
        end

        # Compile the handler location at the call site. Keep the original
        # exception and its frames so a nested failure still points at its origin.
        macro report(exception, software = nil, message = ISM::Error::Default::ExecutionReason,
                     title = ISM::Error::Default::ExecutionTitle, code = ISM::Core::ExitCode::ExecutionFailure)
            {% if software %}
                %context = ISM::Error::Default::InstallerContext % {{software}}
            {% else %}
                if self.is_a?(Class)
                    %context = self.name
                else
                    %context = typeof(self).to_s
                end
            {% end %}

            ISM::Error.show(
                className: %context,
                functionName: {{@def.name.stringify}},
                errorTitle: {{title}},
                error: {{message}},
                errorCode: {{code}},
                information: ISM::Error::Default::Handler % {__FILE__, __LINE__},
                exception: {{exception}})
        end

        # Generated steps run in a single driver, so the phase identifies the failing operation.
        def self.reportStep(exception : Exception, phase : String, software : String, displayName : String)
            label = phase.colorize(Core::Colour::Default::Magenta)

            show(className: Default::StepContext % software,
                 functionName: phase,
                 errorTitle: CommandLine::Default::InstallationTaskFailureTitle,
                 error: CommandLine::Default::InstallationStepFailureMessage % {label, displayName},
                 exception: exception)
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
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
                    if detail.starts_with?("File:") || detail.strip.empty?
                        next
                    end
                    reason = "#{reason} — #{detail.strip}"
                end
            end
            if reason.empty?
                reason = exception.class.name
            end
            Ism.clearInterruptedProgress
            STDERR.puts "\n#{Core::Notification.errorHeading("Software database error", installation: true)}"
            STDERR.puts "Software: #{software.gsub(/[[:cntrl:]]/, " ").colorize(Core::Colour::Default::Red)}"
            STDERR.puts "File: #{path.gsub(/[[:cntrl:]]/, " ")}"
            STDERR.puts "Reason: #{reason.gsub(/[[:cntrl:]]/, " ")[0, 240]}\n"
            Ism.exitProgram(code: Core::ExitCode::ExecutionFailure)
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        # A pre-task failure has no package log. Keep its diagnostics in a private file.
        def self.diagnosticLog(report : String) : String?
            directory = File.join(Ism.settings.rootPath, Path::LogsDirectory)

            unless Dir.exists?(directory)
                return
            end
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
                if title == Default::ExecutionTitle
                    title = Default::InstallerTitle
                end
            elsif title == Default::ExecutionTitle
                title = Default::Operation
            end

            reason = exception.message.presence || error

            if failedProcess
                reason = "#{error} (#{Default::CommandStatus % {functionName, failedProcess}})"
            end
            frames = exception.backtrace? || caller

            if origin = exception.ismOrigin
                frames = frames + [Default::Origin % origin]
            end
            Ism.clearInterruptedProgress
            Core::InstallationOutput.signalTaskNotification(event: "stage-failure")
            if Core::InstallationOutput.taskToken
                if !information.empty?
                    frames = frames + [information]
                end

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

            action = nil

            if exception.is_a?(Component::Registry::SelectionError)
                title = Component::Registry::Default::InvalidAction
                action = exception.action
            end

            summary = reason.lines.find { |line| !line.strip.empty? } || exception.class.name
            summary = summary.strip.gsub(/[[:cntrl:]]/, " ")

            if summary.size > 280
                summary = summary[0, 277] + "..."
            end
            if kernelSymbols
                summary = Core::Notification.colourKernelSymbols(text: summary)
            end
            Core::Notification.error(summary, nil, title: title, logPath: logPath, action: action)
            Core::InstallationOutput.signalTaskNotification(event: Core::InstallationOutput::Default::ReportEnd)
            Ism.exitProgram(code: errorCode)

        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

    end

end
