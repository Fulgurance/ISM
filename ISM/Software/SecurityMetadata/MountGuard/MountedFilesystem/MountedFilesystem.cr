module ISM
    class Software
        class SecurityMetadata
            class MountGuard
                struct MountedFilesystem
                    getter id : String
                    getter point : String, root : String, source : String, type : String, device : String
                    getter readOnly : Bool

                    def initialize(@id, @point, @root, @source, @type, @device, @readOnly)
                    end

                    # A recycled mount number alone cannot establish ownership.
                    def identity : String
                        unique = ChrootMounts.uniqueId(path: point)

                        if unique
                            return "#{id}:#{device}:#{type}:#{unique}"
                        end

                        raise IO::Error.new(ChrootMounts::Default::UnsafeTarget % point)
                    rescue ismFailure
                        ISM::Error.propagate(ismFailure)
                    end
                end
            end
        end
    end
end
