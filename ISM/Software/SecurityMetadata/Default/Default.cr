module ISM
    class Software
        class SecurityMetadata
            module Default
                MissingBootstrapDirectoryRule = "Missing exact security map rule for bootstrap directory %s"
                BootstrapDirectoryModes = {"/root", "/tmp", "/var/tmp"}
            end
        end
    end
end
