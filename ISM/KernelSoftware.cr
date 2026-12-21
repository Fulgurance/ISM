module ISM

    class KernelSoftware < ISM::VirtualSoftware

        def deploy
            super

            if manager = Ism.installationManager
                manager.request(Core::TaskChannel::Operation::InstallKernel)
            elsif autoBuildKernel
                loadNeededKernelOptions
                generateKernelConfiguration
                cleanKernelSources
                buildKernel
                installKernel
            end
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

    end

end
