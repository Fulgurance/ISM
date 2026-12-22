module ISM
    module Core

        # Reads ELF metadata without running the executable or its interpreter.
        def self.getLibraryDependenciesList(path : String) : Array(String)
            if ISM::Core::LibraryDependencies.elfArchitecture(path)
                return ISM::Core::LibraryDependencies.read([path])[path]?.try(&.needed) || [] of String
            end
            return [] of String
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

    end
end
