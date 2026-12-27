module ISM

    class CommandLine

        private def loadFavouriteSelection
            if Dir.exists?(File.join(@hostSettings.targetPath, Path::InstalledSoftwaresDirectory))
                loadInstalledSoftwareDatabase
            end
            loadPendingSoftwareInstallations
            if Dir.exists?(File.join(@hostSettings.targetPath, Path::PortsDirectory))
                loadPortsDatabase
            end
            loadFavouriteGroupsDatabase
            recoverFavourites
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        private def favouriteTarget(request : String) : Software::Information
            matches = completedInstalledSoftwares.select do |software|
                [software.name, software.fullName, software.versionName, software.fullVersionName].any? do |identifier|
                    identifier.downcase == request.downcase
                end
            end

            if matches.empty?
                raise ArgumentError.new(Default::InstalledRemovalNoMatch % request.inspect)
            end

            if matches.size > 1
                names = matches.map(&.fullVersionName).sort.join(", ")
                raise ArgumentError.new(Default::InstalledRemovalAmbiguous % {request.inspect, names})
            end
            return matches.first
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

    end
end
