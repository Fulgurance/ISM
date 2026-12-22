module ISM
    module Core
        class TaskSourceMap
            private struct Installer
                getter start : Int32
                getter path : String
                getter label : String
                getter lines : Array(String)
                getter declaration : Int32?
                getter digits : Int32

                def initialize(@start, @path, @label, @lines, @declaration, @digits)
                end
            end
        end
    end
end
