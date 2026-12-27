module ISM
    class VirtualSoftware < ISM::Software

        def stageSources
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        def check
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        def unpackSources
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        def patch
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        def prepare
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        def configure
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        def build
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        def prepareInstallation
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        def releaseWorkspace
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

    end
end
