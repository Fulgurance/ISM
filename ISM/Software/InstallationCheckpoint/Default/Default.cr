module ISM
    class Software
        class InstallationCheckpoint
            module Default
                Record = "Checkpoint.inf"
                Archive = "Build.tar"
                LateSteps = %w(prepareInstallation recordInstallationInformation install recordNeededKernelOptions clean)
                Final = "Final"
                Build = "build"
                Prepare = "prepareInstallation"
                Invalid = "The saved build is incomplete or damaged"
                Changed = "The installer or build inputs have changed"
                Options = "The selected options have changed"
                Environment = "The build environment or system settings have changed"
                Dependencies = "The installed software or selected dependencies have changed"
                Patches = "The selected patches have changed"
                Sources = "The sources or their signing keys have changed"
                Resume = "Resuming previous installation"
                Discard = "Discarding previous installation progress"
                Unavailable = "Previous build cannot be reused"
                SaveFailed = "Could not save the build checkpoint. Continuing installation."
                Previous = "Last completed step: Build"
                Duration = "Previous build time: "
                Reason = "Reason: "
                LowSpace = "Insufficient free space for a build checkpoint. Continuing installation."
                Method = "The %s function has changed"
                Du = "/usr/bin/du"
                Df = "/usr/bin/df"
                ReserveKiB = 262144_i64
                Tar = "/usr/bin/tar"
                Safe = /\A[A-Za-z0-9_+.-]+\z/
                Variables = %w(PATH CC CXX AR AS LD NM RANLIB STRIP CFLAGS CXXFLAGS CPPFLAGS LDFLAGS MAKEFLAGS PKG_CONFIG_PATH CMAKE_PREFIX_PATH LANG LC_ALL SOURCE_DATE_EPOCH)
            end
        end
    end
end
