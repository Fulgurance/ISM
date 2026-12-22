module ISM
    class Software
        class Information
            class ConfigurationChange
                include Core::Data::Exportable
                def_clone

                property file = String.new
                property section = String.new
                property keyword = String.new
                property operation = String.new
                property previous = String.new
                property current = String.new
                property version = String.new
                property time = String.new
                property beforeDigest = String.new
                property afterDigest = String.new
                property reviewedAt = String.new
            end
        end
    end
end
