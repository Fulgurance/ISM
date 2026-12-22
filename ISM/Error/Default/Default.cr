module ISM
    module Error
        module Default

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
    end
end
