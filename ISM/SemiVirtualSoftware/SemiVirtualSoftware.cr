module ISM
    class SemiVirtualSoftware < ISM::Software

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

        def releaseWorkspace
            if @removeCrossToolchain
                Core::Notification.clean(@information)
                cleanCrossToolchain
            end
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

    end
end
