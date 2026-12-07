module ISM

    module Error

        module Default

            Title = "Internal error"
            InstallerTitle = "Installer failure"
            Help = "#{CommandLine::Default::Name.capitalize} reported this error because the script could not run a system command successfully. Either the script or the command may need to be fixed."
            SystemCommandFailure = "The following system command failed to run: "
            None = "(none)"

        end

        def self.show(  className : String,
                        functionName : String,
                        errorTitle : String,
                        error : String,
                        exception = Exception.new,
                        information = String.new,
                        errorCode = 1,
                        kernelSymbols = false)

            fullLog = "#{exception.message}\n#{exception.backtrace? ? exception.backtrace.join("\n") : ""}"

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
            puts "\n#{errorReport}\n"

            Ism.exitProgram(code: errorCode)

        end

    end

end
