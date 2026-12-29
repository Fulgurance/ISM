module ISM
    class Software
        property installerChecksums = Hash(String, String).new

        def restoreBuildState(state : InstallationCheckpoint)
            @workingTrees = state.trees.to_set
            @generatedTools = state.generatedTools.dup
            @buildEntries = state.directories.to_set
            @mainSourceDirectoryName = state.source
            @information.appliedPatches = state.patches
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

    end
end
