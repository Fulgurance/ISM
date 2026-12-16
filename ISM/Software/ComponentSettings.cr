module ISM

    class Software

        @[ISM::Core::Data::JoinedFields]
        class ComponentSettings

            include ISM::Core::Data::Exportable
            include SelectionSettings

            def self.load(path : String) : ComponentSettings
                if !File.exists?(path)
                    return new
                end

                document = Core::Data.parse(content: File.read(path), source: path)
                document.validateSections("ENABLEDOPTIONS", "DISABLEDOPTIONS", "SELECTEDDEPENDENCIES")
                return fromData(document)
            end

        end

    end

end
