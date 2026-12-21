module ISM

    class PackagedFirmware < ISM::PackagedSoftware

        def deploy
            super

            runDepmodCommand("#{mainKernelVersion}")
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

    end

end
