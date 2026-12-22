module ISM
    class CommandLine
        class MirrorsSettings
            module Default

                FailedToGenerateTheConfigurationFileAtText = "Failed to generate the configuration file at %s"

                DefaultMirror = "Uk"
                MirrorsSettingsFilePath = "#{Path::SettingsDirectory}#{Filename::MirrorsSettings}"

            end
        end
    end
end
