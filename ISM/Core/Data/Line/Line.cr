module ISM
    module Core
        class Data
            struct Line

                getter text : String
                getter number : Int32
                getter children = Array(Line).new

                def initialize(@text, @number)
                end

            end
        end
    end
end
