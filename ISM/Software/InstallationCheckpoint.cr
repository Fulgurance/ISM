module ISM
    class Software
        property installerChecksums = Hash(String, String).new

        def restoreBuildState(state : InstallationCheckpoint, additions : Array(Information))
            @buildDirectory = state.separateBuild
            @generatedTools = state.generatedTools.dup
            @buildDirectoryNames = state.directories
            @mainSourceDirectoryName = state.source
            @additionRequests = state.requests
            @additions = additions
            @information.appliedPatches = state.patches
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

    end
end
