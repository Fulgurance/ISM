module ISM
    module Core
        class InstallationOutput
            module Default

                InterruptedInstallationLog = "Installation stopped before completion."
                InterruptedInstallationSignalLog = "Installation interrupted by SIG%s."
                BuildLogPathPrefix = "Build log: %s"
                UnexpectedInstallationEntryMessage = "The installation task reported more software entries than planned."

                ViewTitle = "Installation output"
                ViewTitleRows = 1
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
        end
    end
end
