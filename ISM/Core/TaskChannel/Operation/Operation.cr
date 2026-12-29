module ISM::Core
    class TaskChannel
        enum Operation : UInt8
            Prepare = 1
            BeginInstallation
            OpenPublication
            ClosePublication
            Clean
            Complete
            CheckKernel
            InstallKernel
            RegisterSoftware
            RegisterInstalledShells
            NextPhase
        end
    end
end
