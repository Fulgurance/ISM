module ISM

    class KernelSoftware < ISM::VirtualSoftware

        def deploy
            super

            if autoBuildKernel
                cleanKernelSources
                loadNeededKernelOptions
                generateKernelConfiguration
                buildKernel
                installKernel
            end
        end

    end

end
