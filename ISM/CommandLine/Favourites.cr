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
                legacy = File.join(@settings.rootPath, Path::FavouriteGroupsDirectory)

                if Dir.exists?(legacy)
                    Dir.glob(File.join(legacy, "*.inf")).sort.each do |file|
                        unless File.info(file, follow_symlinks: false).file?
                            raise ArgumentError.new(FavouriteGroup::Default::InvalidFile % file.inspect)
                        end
                        requested.softwares |= FavouriteGroup.readData(file).softwares
                    end

                    unless @readOnly
                        requested.writeConfiguration
                    end
                end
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

        private def removeMembership(identity : String, groupName : String?) : Bool
            changed = false

            @favouriteGroups.each do |group|
                if groupName && group.name != groupName
                    next
                end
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
