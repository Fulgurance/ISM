module ISM
    module Core
        class LibraryRestarts
            class Report

                getter processes = Hash(Int64, Tuple(String, Array(String))).new
                property incomplete = false

            end
        end
    end
end
