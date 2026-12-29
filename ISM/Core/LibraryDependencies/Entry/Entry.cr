module ISM
    module Core
        class LibraryDependencies
            class Entry

                property architecture : Tuple(UInt8, UInt8, UInt16)?
                property loadable = true
                getter definitions = Set(String).new
                getter requirements = Hash(String, Array(String)).new
                getter needed = Array(String).new
                property soname : String? = nil
                property rpath : String? = nil
                property runpath : String? = nil

            end
        end
    end
end
