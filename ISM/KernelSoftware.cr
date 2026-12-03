module ISM

    class KernelSoftware < ISM::VirtualSoftware

        def deploy
            super

            if autoBuildKernel
                loadNeededKernelOptions
                generateKernelConfiguration
                cleanKernelSources
                buildKernel
                installKernel
            end
        end

    end

end
