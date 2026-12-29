module ISM

    class Software

        module Publication

            def self.services(software : Information)
                lines = software.resources[Default::Services]? || return [] of Regex::MatchData
                records = lines.join("\n").split(/\n(?=    name: )/).map do |block|
                    Default::Service.match(block) || raise ArgumentError.new(Default::Invalid % software.fullName)
                end

                if records.empty? || records.uniq { |service| service[1] }.size != records.size
                    raise ArgumentError.new(Default::Invalid % software.fullName)
                end

                records.select do |service|
                    option = service[4]?

                    if option && !software.options.any? { |item| item.name == option }
                        raise ArgumentError.new(Default::Invalid % software.fullName)
                    end

                    !option || software.option(optionName: option)
                end
            rescue failure
                ISM::Error.propagate(failure)
            end

            def self.provider(key : String)
                names = Ism.registry.choices(key: key)

                if names.size != 1
                    raise ArgumentError.new("Expected a single provider for #{key}")
                end

                candidates = Ism.registry.candidates(key: key).select { |item| item.fullName == names.first }
                selected = (Ism.softwarePlannedForInstallation + Ism.installedSoftwares).find { |item| item.fullName == names.first }

                if selected
                    return candidates.find! { |item| item.fullVersionName == selected.fullVersionName }
                end

                candidates.reject { |item| Ism.blocked?(item) }.max_by(&.versionRank)
            rescue failure
                ISM::Error.propagate(failure)
            end

            def self.verifyManager
                unless provider(key: Default::Init).field(Default::Manager) == Default::Backend
                    raise ArgumentError.new("Selected Init provider has no matching service backend")
                end
            rescue failure
                ISM::Error.propagate(failure)
            end

            # The record belongs to the service and its provider, across releases.
            def self.registration(software, name, stage, automatic, removing = false, existing = false)
                root = Ism.hostSettings.targetPath
                levels = File.join(root, Default::Levels)
                links = Dir.glob(File.join(levels, "*", name))
                identity = Digest::SHA256.hexdigest([software.fullName, name].join("/"))
                directory = File.join(root, ISM::Path::RuntimeDataDirectory, Default::Registrations)
                record = File.join(directory, identity + ".inf")
                previous = File.file?(record) ? PatchInformation.readRegular(path: record).strip : ""
                managed = previous.starts_with?("Automatic ")
                last = previous.split.last? || ""
                active = links.map { |path| File.basename(File.dirname(path)) }.sort
                changed = managed && active != [last]
                desired = stage.downcase
                state = previous

                if removing
                    if changed && active.empty?
                        state = "Disabled"
                    elsif managed && !changed
                        state = "Removed"
                    end

                    active.each do |level|
                        link = File.join(levels, level, name)

                        if level.matches?(Default::Level) && File.symlink?(link) &&
                           File.realpath(link) == File.realpath(File.join(root, Default::ServicePath, name))
                            execute(arguments: ["rc-update", "del", name, level])
                        end
                    end
                elsif changed || (!active.empty? && !managed)
                    state = active.empty? ? "Disabled" : "External " + active.join(",")
                elsif existing && previous.empty? && active.empty?
                    state = "Disabled"
                elsif previous == "Disabled" || previous.starts_with?("External ")
                    return
                elsif automatic && !active.includes?(desired)
                    execute(arguments: ["rc-update", "add", name, desired])

                    if managed && last.matches?(Default::Level)
                        execute(arguments: ["rc-update", "del", name, last])
                    end

                    state = "Automatic " + desired
                end

                if state != previous
                    if File.symlink?(directory)
                        raise ArgumentError.new(Default::Invalid % software.fullName)
                    end

                    Dir.mkdir_p(directory, 0o700)

                    File.tempfile("registration", dir: directory) do |file|
                        file.puts(state)
                        file.close
                        File.rename(file.path, record)
                    end
                end
            rescue failure
                ISM::Error.propagate(failure)
            end

            def self.withdraw(software, removed)
                services(software: software).each do |service|
                    if removed.includes?(Default::ServicePath + service[1])
                        verifyManager
                        registration(software: software, name: service[1], stage: service[2], automatic: false, removing: true)
                    end
                end
            rescue failure
                ISM::Error.propagate(failure)
            end
        end

        def stageServices
            Publication.services(software: @information).each do |service|
                Publication.verifyManager
                definition = service[5]
                destination = File.join(stagedPath, Publication::Default::ServicePath, service[1])

                unless definition == "Staged"
                    location, _, file = definition.partition('/')
                    source = File.join(location == "Work" ? workspacePath : activeBuildPath, file)
                    physical = workspaceFile(path: source)

                    unless File.info(physical, follow_symlinks: false).file?
                        raise ArgumentError.new(Default::Refused)
                    end

                    createDirectory(path: File.dirname(destination))
                    workspaceFile(path: destination)
                    moveFile(path: source, newPath: destination)
                end

                path = workspaceFile(path: destination)

                unless File.info(path, follow_symlinks: false).file?
                    raise ArgumentError.new(Default::Refused)
                end

                File.chmod(path: path, permissions: Default::ServiceMode)
            end
        rescue failure
            ISM::Error.propagate(failure)
        end

        private def requestServiceActivation(paths, previous)
            Publication.services(software: @information).each do |service|
                name = service[1]
                record = Publication::Default::ServicePath + name
                file = File.join(targetPath, record)

                unless paths.includes?(record) && File.info(file, follow_symlinks: false).file?
                    raise ArgumentError.new(Default::Refused)
                end

                Publication.verifyManager
                automatic = autoDeployServices && service[3] == "Automatic"

                Publication.registration(software: @information, name: name, stage: service[2],
                                         automatic: automatic, existing: previous.includes?(record))
            end
        rescue failure
            ISM::Error.propagate(failure)
        end
    end
end
