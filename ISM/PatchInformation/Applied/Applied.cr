module ISM
    class PatchInformation
        # Persist the applied sequence in the installed software's own Information.inf.
        @[Core::Data::JoinedFields]
        class Applied

            include Core::Data::Exportable
            def_clone

            getter id : String
            getter checksum : String
            getter local : Bool
            getter stripLevel : Int32

            getter cves : Array(String)
            getter changedFiles : Array(String)
            # Evidence belongs to the installed sequence and is excluded from patch identity.
            property verifiedSequence = String.new

            def initialize(@id = String.new, @checksum = String.new, @local = false, @stripLevel = 1,
                           @cves = Array(String).new, @changedFiles = Array(String).new)
            end

            def_equals_and_hash @id, @checksum, @local, @stripLevel, @cves, @changedFiles

        end
    end
end
