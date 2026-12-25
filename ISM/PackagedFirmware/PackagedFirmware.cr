module ISM
    class PackagedFirmware < ISM::PackagedSoftware

        protected def maintainTarget

            Publication.modules(version: mainKernelVersion)
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

    end
end
