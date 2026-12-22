module ISM
    class CommandLine
        module Default
            enum InstallationType : UInt8
                New = 0
                Reinstallation = 1
                Upgrade = 2
                Downgrade = 3
                AdditionalVersion = 4
            end
        end
    end
end
