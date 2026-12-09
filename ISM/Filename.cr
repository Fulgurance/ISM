module ISM

    module Filename

        IsmBinary = CommandLine::Default::Name
        TraceLog = "TraceLog.log"
        RequiredLibraries = "RequiredLibraries.cr"
        SystemInformation = "SystemInformation.inf"
        Information = "Information.inf"
        Installer = "Installer.cr"
        Settings = "Settings.inf"
        SoftwareSettings = "Settings.inf"
        PortsSettings = "PortsSettings.inf"
        MirrorsSettings = "MirrorsSettings.inf"
        SelectedKernel = "SelectedKernel.inf"
        SecurityMap = "SecurityMap.inf"
        PublicKey = "PublicKey.inf"
        PublicKeys = "PublicKeys.inf"
        Task = ".#{CommandLine::Default::Name.upcase}.task"

    end

end
