module ISM
    module Storage
        module Activation
            def self.offer(target, expected)
                layers = Registry.read(target: target, name: Default::Layers)

                unless layers && layers.empty? && target.starts_with?("/mnt/") && STDIN.tty? && STDOUT.tty?
                    return
                end

                actual = Discovery.mounts(root: target)

                if actual == expected || actual.any? { |point, id| expected[point]? != id }
                    return
                end

                devices = Discovery.inventory.flat_map { |disk| Discovery.nodes(item: disk) }
                actions = [] of Tuple(String, String, String)

                (expected.keys - actual.keys).sort.each do |point|
                    fs, subvolume, uuid = Array(String).from_json(expected[point])
                    paths = Core::Security.runAsSuperUser(propagate: true) do
                        Discovery.run(name: "blkid", args: ["-c", "/dev/null", "-t", "UUID=#{uuid}", "-o", "device"]).lines
                    end

                    matches = devices.select { |node| paths.includes?(node["path"].as_s) }

                    unless subvolume == "/" && %w(vfat ext4 btrfs).includes?(fs) && matches.size == 1 && paths.size == 1
                        return
                    end

                    node = matches.first
                    path = node["path"].as_s

                    unless node["type"].as_s == "part" && path.matches?(Default::DiskPath) && node["mountpoints"].as_a.all? { |entry| entry.raw.nil? }
                        return
                    end

                    actions << {path, point, fs}
                end

                actions.each do |path, point, fs|
                    puts "    #{path.colorize(:light_blue)}    #{point.colorize(:light_cyan)}    #{fs.colorize(:green)}"
                end

                View.ask(text: "Mount the registered filesystems?")

                if Ism.getUserAgreement
                    Core::Security.runAsSuperUser(propagate: true) do
                        activate(target: target, expected: expected, actions: actions)
                    end
                end
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            def self.activate(target, expected, actions)
                mounted = [] of String
                complete = false

                actions.each do |path, point, fs|
                    dest = File.join(target, point).rstrip('/')
                    parent = dest

                    until parent == "/"
                        info = File.info(parent, follow_symlinks: false)

                        unless info.directory? && info.owner_id == "0" && info.permissions.value & 0o022 == 0
                            raise ArgumentError.new(Default::Unsafe)
                        end

                        parent = File.dirname(parent)
                    end

                    uuid = Array(String).from_json(expected[point]).last
                    found = Discovery.run(name: "blkid", args: ["-p", "-s", "UUID", "-o", "value", path]).strip

                    kind = Discovery.run(name: "blkid", args: ["-p", "-s", "TYPE", "-o", "value", path]).strip

                    unless kind == fs && uuid == found && File.realpath(path) == path && Dir.empty?(dest) && !Discovery.mounts(root: target).has_key?(point)
                        raise ArgumentError.new(Default::Mismatch)
                    end

                    opts = fs == "vfat" ? "umask=0077" : "defaults"

                    Discovery.run(name: "mount", args: ["-t", fs, "-o", opts, path, dest])
                    mounted << dest
                end

                Registry.verify(target: target)

                complete = true
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            ensure
                unless complete
                    mounted.try &.reverse_each { |path| Discovery.run(name: "umount", args: [path]) }
                end
            end
        end
    end
end
