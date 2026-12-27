module ISM
    class Software
        class Information
            class InstalledFile

                include ISM::Core::Data::Exportable
                def_clone

                property attributes = String.new
                property hardLink = String.new
                property kind = String.new
                property owner = String.new
                property group = String.new
                property mode = String.new

                getter path : String
                property checksum : String?
                property retiredSoname : String? = nil
                property installationPass : String? = nil
                property generatedConfiguration = false
                property adoptedConfiguration = false
                property distributedChecksum : String? = nil

                # Stores a path and its optional recorded checksum.
                # Example: directories have a path and no content checksum.
                def initialize(@path : String = String.new, @checksum : String? = nil)
                end

                # Records the installed entry without following symbolic links.
                # Example: a symlink records the SHA-512 of its link target text.
                def self.capture(path : String, installedPath : String) : InstalledFile?
                    return Integrity.capture(logical: path, path: installedPath)
                rescue failure
                    ISM::Error.propagate(failure)
                end

                def describe(info : File::Info)
                    @kind = info.type.to_s
                    @owner = info.owner_id
                    @group = info.group_id
                    @mode = info.permissions.value.to_s(8)
                rescue failure
                    ISM::Error.propagate(failure)
                end

            end
        end
    end
end
