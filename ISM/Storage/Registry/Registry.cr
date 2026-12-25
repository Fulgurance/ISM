module ISM
    module Storage
        module Registry
            def self.root
                File.expand_path(Ism.settings.rootPath).rstrip('/').presence || "/"
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            def self.file(target, name)
                File.join(Default::State, Digest::SHA256.hexdigest(target) + "-" + name)
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            def self.read(target, name)
                path = file(target: target, name: name)

                unless Dir.exists?(Default::State)
                    return nil
                end

                if File.realpath(Default::State) != Default::State || File.info(Default::State).owner_id != "0" || File.info(Default::State).permissions.value & 0o022 != 0
                    raise ArgumentError.new(Default::Unsafe)
                end

                if info = File.info?(path, follow_symlinks: false)
                    unless info.file? && info.owner_id == "0" && info.permissions.value & 0o022 == 0
                        raise ArgumentError.new(Default::Unsafe)
                    end

                    Hash(String, String).from_json(File.read(path))
                end
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            def self.save(target, name, fields)
                Core::Security.runAsSuperUser(propagate: true) do
                    Dir.mkdir_p(Default::State, 0o755)
                    read(target: target, name: name)
                    path = file(target: target, name: name)

                    File.tempfile("storage", dir: Default::State) do |tmp|
                        tmp.print(fields.to_json)
                        tmp.fsync
                        tmp.close
                        File.chmod(tmp.path, 0o644)
                        File.rename(tmp.path, path)
                    end
                end
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            def self.remove(target, name)
                Core::Security.runAsSuperUser(propagate: true) do
                    read(target: target, name: name)
                    File.delete?(file(target: target, name: name))
                end
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            def self.verify(target = root)
                expected = read(target: target, name: Default::ActiveFile)

                if read(target: target, name: Default::Journal)
                    raise ArgumentError.new("Interrupted storage transaction. Inspect the disk before recovery.")
                end

                if expected
                    actual = Discovery.mounts(root: Discovery.canonical(path: target))

                    unless (actual.keys - expected.keys).empty?
                        raise ArgumentError.new(Default::Mismatch)
                    end

                    expected.each do |point, id|
                        unless actual.has_key?(point)
                            raise ArgumentError.new(Default::Missing)
                        end

                        if actual[point] != id
                            raise ArgumentError.new(Default::Mismatch)
                        end
                    end
                elsif target != "/" && !Discovery.mounts(root: Discovery.canonical(path: target)).has_key?("/")
                    raise ArgumentError.new(Default::NoTarget)
                end
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            def self.register(target)
                root = Discovery.canonical(path: target)

                if read(target: root, name: Default::Journal) || read(target: root, name: Default::PendingFile)
                    raise ArgumentError.new("Review pending storage before registering this target")
                end

                if expected = read(target: root, name: Default::ActiveFile)
                    Activation.offer(target: root, expected: expected)
                    verify(target: root)
                    return true
                end

                mounts = Discovery.mounts(root: root)

                unless mounts.has_key?("/")
                    unless mounts.empty? && Dir.empty?(root)
                        raise ArgumentError.new(Default::NoTarget)
                    end

                    puts Default::NoTarget
                    return false
                end

                View.register(target: root, mounts: mounts)

                unless Ism.getUserAgreement
                    return nil
                end

                unless mounts == Discovery.mounts(root: root)
                    raise ArgumentError.new(Default::Mismatch)
                end

                save(target: root, name: Default::ActiveFile, fields: mounts)
                true
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            def self.pending
                read(target: root, name: Default::PendingFile)
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            def self.plan(args)
                target = root
                disk = Discovery.select(path: args.first)
                options = args[1..]
                layout = Layout.new.parse(args: options, capacity: disk["size"].as_i64, efi: Dir.exists?("/sys/firmware/efi"))

                View.plan(disk: disk, layout: layout, target: target)

                if layout.simulate
                    puts "    Simulation only"
                    return
                end

                Transaction.check(target: target, disk: disk, layout: layout)
                fields = {"path" => args.first, "identity" => Discovery.identity(item: disk), "snapshot" => Digest::SHA256.hexdigest(disk.to_json), "args" => options.to_json, "boot" => layout.boot}
                previous = pending

                if fields == previous
                    puts "    No changes needed"
                    return
                end

                puts "    Confirmation saves the plan. The disk stays unchanged."
                View.ask(text: previous ? "Replace the pending storage plan?" : "Confirm this storage plan?")

                if Ism.getUserAgreement
                    save(target: target, name: Default::PendingFile, fields: fields)
                    puts "\n    #{Default::Pending}"
                end
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end
        end
    end
end
