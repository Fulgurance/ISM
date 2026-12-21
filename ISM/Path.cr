module ISM

    module Path

        IsmDirectory = "#{CommandLine::Default::Name}/"
        BinaryDirectory = "bin/"
        ToolsDirectory = "tools/"
        SourcesDirectory = "sources/"
        RuntimeDataDirectory = "var/#{IsmDirectory}"
        TemporaryDirectory = "tmp/#{IsmDirectory}"
        LogsDirectory = "var/log/#{IsmDirectory}"
        LibraryDirectory = "usr/lib/#{IsmDirectory}"
        SettingsDirectory = "#{RuntimeDataDirectory}settings/"
        PortsDirectory = "#{RuntimeDataDirectory}ports/"
        KeyringDirectory = "#{RuntimeDataDirectory}keyring/"
        KernelOptionsDirectory = "#{RuntimeDataDirectory}kerneloptions/"
        NeededKernelOptionsDirectory = "#{RuntimeDataDirectory}neededkerneloptions/"
        SoftwaresDirectory = "#{RuntimeDataDirectory}softwares/"
        InstalledSoftwaresDirectory = "#{RuntimeDataDirectory}installedsoftwares/"
        InstallationCheckpointsDirectory = "#{RuntimeDataDirectory}installationcheckpoints/"
        PendingInstallationsDirectory = "#{RuntimeDataDirectory}pendinginstallations/"
        SettingsComponentsDirectory = "#{SettingsDirectory}components/"
        SettingsSoftwaresDirectory = "#{SettingsDirectory}softwares/"
        BuiltSoftwaresDirectory = "#{TemporaryDirectory}builtsoftwares/"
        MirrorsDirectory = "#{RuntimeDataDirectory}mirrors/"
        PatchesDirectory = "#{RuntimeDataDirectory}patches/"
        PlanDirectory = "#{RuntimeDataDirectory}plan/"
        RequestedFile = "#{PlanDirectory}Requested.inf"
        AppliedFile = "#{PlanDirectory}Applied.inf"
        FavouriteGroupsDirectory = "#{RuntimeDataDirectory}favouritegroups/"

    end

end
