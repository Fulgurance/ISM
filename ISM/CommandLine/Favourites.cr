module ISM

    class CommandLine

        private def loadFavouriteGroupsDatabase
            @favouriteGroups.clear
            directory = File.join(@settings.rootPath, Path::FavouriteGroupsDirectory)
            if Dir.exists?(directory)
                Dir.children(directory).sort.each do |filename|
                    next unless filename.ends_with?(".inf")
                    name = filename.rchop(".inf")
                    path = FavouriteGroup.filePath(name)
                    unless File.info(path, follow_symlinks: false).file?
                        raise ArgumentError.new(FavouriteGroup::Default::InvalidFile % path.inspect)
                    end
                    group = FavouriteGroup.readData(path)
                    if group.name != name
                        raise ArgumentError.new(FavouriteGroup::Default::InvalidFile % path.inspect)
                    end
                    @favouriteGroups << group
                end
            end
            unless @favouriteGroups.any? { |group| group.name == FavouriteGroup::Default::Name }
                @favouriteGroups.unshift(FavouriteGroup.new)
            end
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
        end

        private def favouriteReceipts : Array(String)
            directory = pendingSoftwareInstallationsDirectory
            return Array(String).new unless Dir.exists?(directory)
            return Dir.children(directory).select { |name| FavouriteGroup::Default::ReceiptPattern.matches?(name) }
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
                    next unless transfer || requested
                    group.softwares.delete(previous) if previous
                    group.softwares |= [identity]
                    group.writeConfiguration unless @readOnly
                end
                File.delete(path) unless @readOnly
            end
        end

        private def removeMembership(identity : String, groupName : String?) : Bool
            changed = false
            @favouriteGroups.each do |group|
                next if groupName && group.name != groupName
                if group.softwares.delete(identity)
                    group.writeConfiguration
                    changed = true
                end
            end
            return changed
        end

    end

end
