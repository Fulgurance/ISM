module ISM

    class KernelSourcesSoftware < ISM::Software

        def prepareInstallation
            super

            prepareKernelSourcesInstallation
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

    end

end
