module ISM
    class CommandLine

        private def loadFavouriteGroupsDatabase
            @favouriteGroups.clear
            path = FavouriteGroup.filePath

            if File.exists?(path)
                unless File.info(path, follow_symlinks: false).file?
                    raise ArgumentError.new(FavouriteGroup::Default::InvalidFile % path.inspect)
                end

                requested = FavouriteGroup.readData(path)

                unless requested.name == FavouriteGroup::Default::Name
                    raise ArgumentError.new(FavouriteGroup::Default::InvalidFile % path.inspect)
                end
            else
                requested = FavouriteGroup.new
            end

            @favouriteGroups << requested
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        private def commitInstallation(software : Software::Information, favourite : Bool) : Bool
            identity = software.fullVersionName
            marker = pendingSoftwareInstallationPath(identity: identity)

            if software.passEnabled || (!favourite && File.read_lines(marker).size == 1)
                File.delete(marker)
                return false
            end
            unless File.file?(software.installedFilePath)
                raise IO::Error.new(FavouriteGroup::Default::MissingRecord % identity)
            end

            suffix = favourite ? FavouriteGroup::Default::AddReceipt : FavouriteGroup::Default::TransferReceipt
            File.rename(marker, "#{marker}#{suffix}")
            return true
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        private def favouriteReceipts : Array(String)
            directory = pendingSoftwareInstallationsDirectory

            unless Dir.exists?(directory)
                return Array(String).new
            end
            return Dir.children(directory).select { |name| FavouriteGroup::Default::ReceiptPattern.matches?(name) }
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        # Renaming the pending marker commits the installation. Repeating a group update is harmless.
        private def recoverFavourites
            favouriteReceipts.each do |name|
                path = File.join(pendingSoftwareInstallationsDirectory, name)

                unless File.info(path, follow_symlinks: false).file?
                    raise ArgumentError.new(FavouriteGroup::Default::InvalidFile % path.inspect)
                end

                lines = File.read_lines(path)

                if lines.empty? || lines.size > 2
                    raise ArgumentError.new(FavouriteGroup::Default::InvalidFile % path.inspect)
                end

                identity = lines.first
                previous = lines[1]?

                if !name.starts_with?(Digest::SHA256.hexdigest(identity)) ||
                   !@installedSoftwares.any? { |item| item.fullVersionName == identity && File.file?(item.installedFilePath) }
                    raise ArgumentError.new(FavouriteGroup::Default::MissingRecord % identity.inspect)
                end

                @favouriteGroups.each do |group|
                    transfer = previous && group.softwares.includes?(previous)
                    requested = name.ends_with?(FavouriteGroup::Default::AddReceipt) && group.name == FavouriteGroup::Default::Name

                    unless transfer || requested
                        next
                    end
                    if previous
                        group.softwares.delete(previous)
                    end

                    group.softwares |= [identity]

                    unless @readOnly
                        group.writeConfiguration
                    end
                end
                unless @readOnly
                    File.delete(path)
                end
            end
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        private def removeMembership(identity : String) : Bool
            changed = false

            @favouriteGroups.each do |group|
                if group.softwares.delete(identity)
                    group.writeConfiguration
                    changed = true
                end
            end
            return changed
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

    end
end
