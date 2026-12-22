module ISM
    class ShellRegistry
        module Default
            Registry = Software::Information::ShellRegistryPath
            Accounts = "etc/passwd"
            Marker = "# ISM login shell "
        end
    end
end
