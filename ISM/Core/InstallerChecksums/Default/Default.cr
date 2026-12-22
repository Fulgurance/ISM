module ISM
    module Core
        module InstallerChecksums
            module Default
                Late = Software::InstallationCheckpoint::Default::LateSteps
                State = %w(@information @buildDirectory @buildDirectoryNames @mainSourceDirectoryName)
                Unsafe = Late + %w(recordHandleChroot recordCrossToolchainAsFullyBuilt allowFileReplacement declareDefaultSymlink allowInstalledSymlinkReplacement)
            end
        end
    end
end
