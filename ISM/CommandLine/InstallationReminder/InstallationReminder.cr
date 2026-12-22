module ISM
    class CommandLine
        module InstallationReminder
            Title = " Warning: Local changes may affect this build "
            Variables = "Build environment"
            Additional = "Additional dependencies"
            Excluded = "Excluded dependencies"
            Selections = "Locally selected dependencies"
            Restricted = "Provider selected due to blacklist"
            Patches = "Applied local patches"
            Hidden = "(value hidden)"
            SafeFlags = /\A(?:-(?:O[0-3sg]|pipe|march=native|g|flto|fPIC|Wall)(?: +|$))+\z/
            SafePython = /\A\/usr\/(?:lib(?:64)?\/python\/[0-9.]+\/)?bin\/python[0-9.]*\z/
        end
    end
end
