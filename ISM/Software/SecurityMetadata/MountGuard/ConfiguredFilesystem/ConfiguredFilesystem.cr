module ISM
    class Software
        class SecurityMetadata
            class MountGuard
                private struct ConfiguredFilesystem
                    getter source : String, type : String, options : Array(String)

                    def initialize(@source, @type, @options)
                    end
                end
            end
        end
    end
end
