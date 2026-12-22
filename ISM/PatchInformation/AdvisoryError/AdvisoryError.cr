module ISM
    class PatchInformation
        class AdvisoryError < ArgumentError
            getter title : String
            getter action : String

            def initialize(@title, @action, message : String)
                super(message)
            end
        end
    end
end
