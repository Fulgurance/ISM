module ISM
    class Software
        class Information
            class ConfigurationDefault
                include Core::Data::Exportable
                def_clone

                property file = String.new
                property section = String.new
                property keyword = String.new
                property value : String? = nil
            end
        end
    end
end
