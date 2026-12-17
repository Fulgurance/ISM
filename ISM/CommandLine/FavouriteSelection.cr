module ISM

    class CommandLine

        private def loadFavouriteSelection
            loadInstalledSoftwareDatabase if Dir.exists?(File.join(@settings.rootPath, Path::InstalledSoftwaresDirectory))
            loadPendingSoftwareInstallations
            loadPortsDatabase if Dir.exists?(File.join(@settings.rootPath, Path::PortsDirectory))
            loadFavouriteGroupsDatabase
            recoverFavourites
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
        end

        private def favouriteLabel(software : Software::Information) : String
            port = ISM::Port.colouredDisplayName(name: software.port)
            return "#{port}:#{software.name.colorize(Core::Colour::Default::Green)} /#{software.version.colorize(Core::Colour::Default::SoftwareVersion)}/"
        end

        def changeFavourite(request : String, groupName : String?, add : Bool)
            software = favouriteTarget(request, add)
            identity = software ? software.fullVersionName : request
            groupName ||= FavouriteGroup::Default::Name if add
            FavouriteGroup.filePath(groupName) if groupName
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
        end

        def showFavouriteGroup(groupName : String?)
            if groupName
                showFavourites(groupName: groupName)
                return
            end
            puts FavouriteGroup::Default::Empty if @favouriteGroups.empty?
            @favouriteGroups.sort_by(&.name).each_with_index do |group, index|
                puts "    [#{(index + 1).colorize(Core::Colour::Default::Green)}] #{group.name.colorize(Core::Colour::Default::Purple)}"
            end
        end

        def showFavourites(groupName : String?)
            FavouriteGroup.filePath(groupName) if groupName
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
                puts FavouriteGroup::Default::Empty if group.softwares.empty?
                group.softwares.uniq.sort.each_with_index do |identity, index|
                    Core::Notification.separator if index > 0
                    software = installed[identity]?
                    label = software ? favouriteLabel(software) : FavouriteGroup::Default::Unavailable % identity.inspect
                    puts "    [#{(index + 1).colorize(Core::Colour::Default::Green)}] #{label}"
                end
            end
        end

    end

end
