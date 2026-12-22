module ISM
    module Core
        class BuildEnvironment
            struct Entry

                getter scope : String
                getter provider : String
                getter name : String
                getter operation : String
                getter path : String

                def initialize(@scope, @provider, @name, @operation, @path)
                end

            end
        end
    end
end
