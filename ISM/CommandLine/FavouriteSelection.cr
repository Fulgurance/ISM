module ISM

    class CommandLine

        private def loadFavouriteSelection
            if Dir.exists?(File.join(@settings.rootPath, Path::InstalledSoftwaresDirectory))
                loadInstalledSoftwareDatabase
            end
            loadPendingSoftwareInstallations
            if Dir.exists?(File.join(@settings.rootPath, Path::PortsDirectory))
                loadPortsDatabase
            end
            loadFavouriteGroupsDatabase
            recoverFavourites
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        private def favouriteTarget(request : String, add : Bool) : Software::Information?
            matches = completedInstalledSoftwares.select do |software|
                [software.name, software.fullName, software.versionName, software.fullVersionName].any? do |identifier|
                    identifier.downcase == request.downcase
                end
            end
            if matches.empty?
                if !add && !@pendingSoftwareInstallations.includes?(request) && @favouriteGroups.any? { |group| group.softwares.includes?(request) }
                    return nil
                end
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

        private def favouriteLabel(software : Software::Information) : String
            port = ISM::Port.colouredDisplayName(name: software.port)
            return "#{port}:#{software.name.colorize(Core::Colour::Default::Green)} /#{software.version.colorize(Core::Colour::Default::SoftwareVersion)}/"
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        def changeFavourite(request : String, groupName : String?, add : Bool)
            software = favouriteTarget(request, add)
            identity = software ? software.fullVersionName : request

            if add
                groupName ||= FavouriteGroup::Default::Name
            end
            if groupName
                FavouriteGroup.filePath(groupName)
            end
            group = @favouriteGroups.find { |entry| entry.name == groupName }

            if add
                group ||= FavouriteGroup.new(name: groupName.not_nil!)

                if group.softwares.includes?(identity)
                    message = FavouriteGroup::Default::AlreadyAdded
                else
                    Dir.mkdir_p(File.dirname(FavouriteGroup.filePath(group.name)))
                    group.softwares << identity
                    group.writeConfiguration
                    message = FavouriteGroup::Default::Added
                end
            else
                if groupName && !group
                    raise ArgumentError.new(FavouriteGroup::Default::MissingGroup % groupName)
                end
                changed = removeMembership(identity, groupName)
                message = changed ? FavouriteGroup::Default::Removed : FavouriteGroup::Default::NotMember
            end
            label = groupName || FavouriteGroup::Default::AllGroups
            target = software ? favouriteLabel(software) : identity.inspect
            Core::Notification.runningProcess(message: message % {target, label.colorize(Core::Colour::Default::Purple)})
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        def showFavouriteGroup(groupName : String?)
            if groupName
                showFavourites(groupName: groupName)
                return
            end
            if @favouriteGroups.empty?
                puts FavouriteGroup::Default::Empty
            end
            @favouriteGroups.sort_by(&.name).each_with_index do |group, index|
                puts "    [#{(index + 1).colorize(Core::Colour::Default::Green)}] #{group.name.colorize(Core::Colour::Default::Purple)}"
            end
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        def showFavourites(groupName : String?)
            if groupName
                FavouriteGroup.filePath(groupName)
            end
            groups = @favouriteGroups.select { |group| groupName.nil? || group.name == groupName }

            if groups.empty?
                raise ArgumentError.new(FavouriteGroup::Default::MissingGroup % groupName)
            end
            installed = completedInstalledSoftwares.to_h { |entry| {entry.fullVersionName, entry} }

            if groupName.nil?
                groups.reject! { |group| group.softwares.empty? }
                if groups.empty?
                    puts FavouriteGroup::Default::Empty
                    return
                end
            end
            groups.each do |group|
                puts
                Core::Notification.installationBand(text: group.name, terminal: Core::Terminal.supportsAnimation)
                puts
                if group.softwares.empty?
                    puts FavouriteGroup::Default::Empty
                end
                group.softwares.uniq.sort.each_with_index do |identity, index|
                    if index > 0
                        Core::Notification.separator
                    end
                    software = installed[identity]?
                    label = software ? favouriteLabel(software) : FavouriteGroup::Default::Unavailable % identity.inspect
                    puts "    [#{(index + 1).colorize(Core::Colour::Default::Green)}] #{label}"
                end
            end
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

    end

end
