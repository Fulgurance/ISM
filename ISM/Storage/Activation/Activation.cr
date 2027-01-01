module ISM
    module Storage
        module Activation
            # Read all UUID candidates together. Refresh after confirmation before attaching anything.
            private def self.candidates
                listing = Core::Security.runAsSuperUser(propagate: true) do
                    Discovery.run(name: "lsblk", args: Default::IdentifierListing)
                end

                identifiers = Hash(String, Array(String)).new { |map, key| map[key] = [] of String }

                JSON.parse(listing)["blockdevices"].as_a.each do |entry|
                    identifiers[entry["uuid"].to_s] << entry["path"].as_s
                end

                identifiers
            rescue failure
                ISM::Error.propagate(failure)
            end

            def self.offer(target, expected)
                layers = Registry.read(target: target, name: Default::Layers)

                unless (!layers || layers.empty?) && target.starts_with?("/mnt/") && STDIN.tty? && STDOUT.tty?
                    raise ArgumentError.new(Default::Manual)
                end

                actual = Discovery.mounts(root: target)

                if actual == expected || actual.any? { |point, id| expected[point]? != id }
                    raise ArgumentError.new(Default::Manual)
                end

                if !actual.empty? && !actual.has_key?("/")
                    raise ArgumentError.new(Default::Manual)
                end

                identifiers = candidates
                devices = Discovery.inventory.flat_map { |disk| Discovery.nodes(item: disk) }
                actions = [] of Tuple(String, String, String)

                (expected.keys - actual.keys).sort.each do |point|
                    identity = Array(String).from_json(expected[point])
                    fs, subvolume, uuid = identity

                    unless subvolume == "/" && Default::MountOptions.has_key?(fs) && uuid.matches?(/\A[0-9a-fA-F-]+\z/) && point.matches?(Default::Destination)
                        raise ArgumentError.new(Default::Manual)
                    end

                    paths = identifiers[uuid]

                    matches = devices.select { |node| paths.includes?(node["path"].as_s) }

                    unless matches.size == 1 && paths.size == 1
                        raise ArgumentError.new(Default::Manual)
                    end

                    node = matches.first
                    path = node["path"].as_s

                    unless node["type"].as_s == "part" && path.matches?(Default::DiskPath) && node["mountpoints"].as_a.all? { |entry| entry.raw.nil? }
                        raise ArgumentError.new(Default::Manual)
                    end

                    actions << {path, point, fs}
                end

                actions.each do |path, point, fs|
                    opts = options(fs: fs, value: expected[point])

                    puts "    #{path.colorize(Core::Colour::Default::Purple)}    #{point.colorize(Core::Colour::Default::Purple)}    #{fs.colorize(:green)}    #{opts}"
                end

                View.ask(text: "Mount the registered filesystems?")

                unless Ism.getUserAgreement
                    return false
                end

                Core::Security.runAsSuperUser(propagate: true) do
                    unless Registry.read(target: target, name: Default::ActiveFile) == expected && Discovery.mounts(root: target) == actual
                        raise ArgumentError.new(Default::RegistrationChanged)
                    end

                    Core::Operation.transaction do
                        activate(target: target, expected: expected, actions: actions)
                    end
                end

                true
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            def self.options(fs, value)
                flags = Array(String).from_json(value)[3]?.try(&.split(',')) || [] of String

                unless (flags - Default::MountFlags).empty?
                    raise ArgumentError.new(Default::Unsafe)
                end

                ([Default::MountOptions[fs]] + flags).join(',')
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            def self.activate(target, expected, actions)
                mounted = [] of Core::Linux::Mount::Ownership
                complete = false
                managed = Registry.read(target: target, name: Default::Layers)
                service = Core::Security::Default::Id.to_s

                identifiers = candidates

                actions.each do |path, point, fs|
                    dest = File.join(target, point).rstrip('/')
                    parent = dest

                    until parent == "/"
                        info = File.info(parent, follow_symlinks: false)

                        unless Target.protected?(info: info)
                            pointInTarget = parent.lchop(target).presence || "/"
                            identity = expected[pointInTarget]?

                            unless managed && identity && (parent == target || parent.starts_with?(target + "/")) &&
                                   info.directory? && info.owner_id == service && info.group_id == service &&
                                   (info.permissions.value & Default::SharedWrite).zero? &&
                                   Discovery.mounts(root: target)[pointInTarget]? == identity
                                raise ArgumentError.new(Default::Unsafe)
                            end
                        end

                        parent = File.dirname(parent)
                    end

                    uuid = Array(String).from_json(expected[point])[2]

                    unless identifiers[uuid] == [path] && File.realpath(path) == path && File.info(path).type.block_device? &&
                           File.realpath(dest) == dest && Discovery.vacant(target: dest)
                        raise ArgumentError.new(Default::MountChanged % dest)
                    end

                    opts = options(fs: fs, value: expected[point])

                    Core::Operation.boundary
                    Discovery.attach(device: path, path: dest, kind: fs, uuid: uuid, options: opts, mounted: mounted)
                end

                Core::Operation.boundary
                mounted.each { |owner| Core::Linux::Mount.confirm(owner: owner) }
                Registry.verify(target: target)

                complete = true
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            ensure
                unless complete
                    mounted.try { |entries| Core::Linux::Mount.rollback(mounts: entries) }
                end
            end
        end
    end
end
