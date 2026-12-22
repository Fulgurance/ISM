module ISM
    module Core
        class TaskSourceMap
            private struct Location
                getter kind : String
                getter path : String
                getter line : Int32
                getter column : Int32
                getter function : String
                getter installer : Installer?

                def initialize(@kind, @path, @line, @column, @function, @installer = nil)
                end
            end
        end
    end
end
