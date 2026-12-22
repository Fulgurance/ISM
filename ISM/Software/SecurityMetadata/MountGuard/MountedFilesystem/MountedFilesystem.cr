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

                        if type == "tmpfs" && point.ends_with?("/run")
                            return "#{id}:#{device}:#{type}:#{ChrootMounts.runtimeToken(path: point)}"
                        end

                        return "#{id}:#{device}:#{type}:#{Digest::SHA256.hexdigest(source)}"
                    rescue ismFailure
                        ISM::Error.propagate(ismFailure)
                    end
                end
            end
        end
    end
end
