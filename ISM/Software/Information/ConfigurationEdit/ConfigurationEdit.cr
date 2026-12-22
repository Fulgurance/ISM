module ISM
    class Software
        class Information
            class ConfigurationEdit
                include Core::Data::Exportable
                def_clone

                property file = String.new
                property keyword = String.new
                property previous = String.new
                property current = String.new
                property time = String.new
                property section = String.new
                property automatic = false
                property requester = String.new
                property transaction = String.new
                property beforeDigest = String.new
                property afterDigest = String.new
            end
        end
    end
end
