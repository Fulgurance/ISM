module ISM

    class SemiVirtualSoftware < ISM::Software

        def download
        end

        def check
        end

        def extract
        end

        def patch
        end

        def prepare
        end

        def configure
        end

        def build
        end

        def clean
            if @removeCrossToolchain
                Core::Notification.clean(@information)
                cleanCrossToolchain
            end
        end

    end

end
