module ISM

    module Core

        module ExitCode

            Success = 0
            ExecutionFailure = 1
            ExecutedAsSuperUser = 2
            MissingIsmGroupMembership = 3
            InvalidArgument = 4
            InvalidSetting = 5
            ChrootPathNotConfigured = 6
            SoftwareNotFound = 7
            SoftwareVersionUnavailable = 8
            AmbiguousSoftwareName = 9

            DependencyResolutionFailure = 10
            CircularDependency = 11
            MissingSelectedDependency = 12
            UnconfiguredSystemComponent = 13
            TaskCompilationFailure = 14
            TaskExecutionFailure = 15
            DependencyConflict = 16
            UnknownComponent = 17
            UnknownOption = 18

            InstallationFailure = 20
            UninstallationFailure = 21
            UpdateFailure = 22
            CleanupFailure = 23
            ExternalCommandFailure = 24

            PortOpenFailure = 30
            PortNotOpen = 31
            SynchronizationFailure = 32

            SystemAccessFailure = 40
            AccountConflict = 41
            AccountOperationFailure = 42
            SecurityMapFailure = 43
            AdvisoryLookupFailure = 44
            AuditFailure = 45
            KeyringFailure = 46

            KernelConfigurationFailure = 50
            KernelSearchFailure = 51

            OperationBusy = 75

            PatchOperationFailure = 90
            PatchVerificationFailure = 91

            SignalOffset = 128

            module UserAdd

                NameAlreadyInUse = 9

            end

            module UserDel

                UserDoesNotExist = 6

            end

            module GroupAdd

                GroupAlreadyExists = 9

            end

            module GroupDel

                GroupDoesNotExist = 6

            end

            module Chattr

                ExecutionFailure = 1

            end

            # Only a generated task can return an ISM status. An unknown failure becomes TaskExecutionFailure.
            # Example: a task that reports AccountConflict preserves that result in the parent.
            def self.taskFailure(status : Process::Status) : Int32
                signal = status.exit_signal?

                if signal
                    return SignalOffset + signal.value
                end

                code = status.exit_code

                case code
                when ExecutionFailure, ExecutedAsSuperUser, MissingIsmGroupMembership,
                     InvalidArgument, InvalidSetting, ChrootPathNotConfigured,
                     SoftwareNotFound, SoftwareVersionUnavailable, AmbiguousSoftwareName,
                     DependencyResolutionFailure, CircularDependency, MissingSelectedDependency,
                     UnconfiguredSystemComponent, TaskCompilationFailure, TaskExecutionFailure,
                     DependencyConflict, UnknownComponent, UnknownOption,
                     InstallationFailure, UninstallationFailure, UpdateFailure,
                     CleanupFailure, ExternalCommandFailure, PortOpenFailure,
                     PortNotOpen, SynchronizationFailure, SystemAccessFailure,
                     AccountConflict, AccountOperationFailure, SecurityMapFailure,
                     AdvisoryLookupFailure, AuditFailure, KeyringFailure,
                     KernelConfigurationFailure, KernelSearchFailure, OperationBusy,
                     PatchOperationFailure, PatchVerificationFailure, SignalOffset + Signal::INT.value,
                     SignalOffset + Signal::HUP.value, SignalOffset + Signal::TERM.value
                    return code
                else
                    return TaskExecutionFailure
                end
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

        end

    end

end
