module ISM

    class Software

        class SecuritySelinux

            include ISM::Core::Data::Exportable

            def self.fromData(document : Core::Data)
                document.validateSections("LABEL")
                object = new
                object.loadData(document)
                return object
            end

            getter label : String?

            def initialize(@label : String? = nil)
            end

        end

    end

end
