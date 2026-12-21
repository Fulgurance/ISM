module ISM

    class Software

        class SecurityAcl

            include ISM::Core::Data::Exportable

            def self.fromData(document : Core::Data)
                document.validateSections("PERMISSIONS", "DEFAULT_CHILD_PERMISSIONS")
                object = new
                object.loadData(document)
                return object
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            getter permissions : Array(String)
            getter defaultChildPermissions : Array(String)

            def initialize( @permissions = Array(String).new,
                            @defaultChildPermissions = Array(String).new)
            end

            def writeData(io : IO, depth : Int32 = 0)
                unless @permissions.empty?
                    Core::Data.writeField(io, "PERMISSIONS", @permissions, depth)
                end
                unless @defaultChildPermissions.empty?
                    Core::Data.writeField(io, "DEFAULT_CHILD_PERMISSIONS", @defaultChildPermissions, depth)
                end
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

        end

    end

end
