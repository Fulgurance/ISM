module ISM

    module Filename

        IsmBinary = CommandLine::Default::Name
        TraceLog = "TraceLog.log"
        RequiredLibraries = "RequiredLibraries.cr"
        SystemInformation = "SystemInformation.json"
        Information = "Information.inf"
        Installer = "Installer.cr"
        Settings = "Settings.json"
        SoftwareSettings = "Settings.inf"
        PortsSettings = "PortsSettings.json"
        MirrorsSettings = "MirrorsSettings.json"
        SelectedKernel = "SelectedKernel.json"
        SecurityMap = "SecurityMap.json"
        PublicKey = "PublicKey.json"
        PublicKeys = "PublicKeys.json"
        Task = ".#{CommandLine::Default::Name.upcase}.task"

    end

end
