module ISM

    module Error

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

            details = exception.message.to_s
            reason = Core::Interface.summary(details, exception.class.name)
            Ism.clearInterruptedProgress
            STDERR.puts "\n#{Core::Notification.errorHeading("Software database error", installation: true)}"
            STDERR.puts "Software: #{software.gsub(/[[:cntrl:]]/, " ").colorize(Core::Colour::Default::Red)}"
            STDERR.puts "File: #{path.gsub(/[[:cntrl:]]/, " ")}"
            STDERR.puts "Reason: #{reason}\n"
            Ism.exitProgram(code: Core::ExitCode::ExecutionFailure)
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        # A pre-task failure has no package log. Keep its diagnostics in a private file.
        def self.diagnosticLog(report : String) : String?
            if session = ISM::Log.current
                session.diagnostic(report: report)

                if session.broken?
                    return nil
                end

                session.notified = true
                return session.path
            end

            directory = File.join(Ism.hostSettings.targetPath, Path::LogsDirectory)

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
                if exception.is_a?(Component::Registry::RequiredChoice)
                    Core::Interface.problem(exception.title, exception.message.to_s, exception.action)
                else
                    Core::Notification.error(Core::Interface.summary(exception.message.to_s, exception.class.name), nil, title: Core::Interface::Default::ProblemHeading)
                end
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

            if exception.is_a?(Storage::DiskLocked)
                Storage::View.locked(device: exception.device, logPath: logPath)
                Ism.exitProgram(code: errorCode)
            end

            if ISM::Log.storageFailure
                summary = ISM::Log::Session.safe(text: reason)

                Core::Notification.error(summary, nil, title: Storage::Default::FailedTitle, action: Storage::Default::Inspect, logPath: logPath)
                Ism.exitProgram(code: errorCode)
            end

            conflict = Core::Interface.conflictReport(reason, logPath)

            if !conflict.empty? || exception.is_a?(Component::Registry::SelectionError)
                unless Core::InstallationOutput.taskToken
                    if exception.is_a?(Component::Registry::SelectionError)
                        Core::Interface.problem(exception.title, reason, exception.action, logPath)
                    else
                        STDERR.puts conflict
                    end
                end
                Core::InstallationOutput.signalTaskNotification(event: Core::InstallationOutput::Default::ReportEnd)
                Ism.exitProgram(code: errorCode)
            end

            summary = Core::Interface.summary(reason, exception.class.name)

            if kernelSymbols
                summary = Core::Notification.colourKernelSymbols(text: summary)
            end
            Core::Notification.error(summary, nil, title: title, logPath: logPath)
            Core::InstallationOutput.signalTaskNotification(event: Core::InstallationOutput::Default::ReportEnd)
            Ism.exitProgram(code: errorCode)

        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

    end
end
