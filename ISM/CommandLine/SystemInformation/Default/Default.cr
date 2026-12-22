module ISM
    class CommandLine
        class SystemInformation
            module Default

                FailedToGenerateTheConfigurationFileAtText = "Failed to generate the configuration file at %s"
                FailedToWriteTheConfigurationFileToText = "Failed to write the configuration file to %s"

                SystemInformationFilePath = "#{Path::SettingsDirectory}#{Filename::SystemInformation}"

            end
        end
    end
end
