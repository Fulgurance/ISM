module ISM
    module Core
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
        end
    end
end
