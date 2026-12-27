module ISM

    module Storage

        module Registry

            def self.root
                File.expand_path(Ism.planningRoot || Ism.hostSettings.targetPath).rstrip('/').presence || "/"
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

            def self.checkJournal(target)
                if journal = read(target: target, name: Default::Journal)
                    View.interrupted(target: target, journal: journal)
                    Ism.exitProgram(code: Core::ExitCode::ExecutionFailure)
                end
            rescue failure
                ISM::Error.propagate(failure)
            end

            def self.verify(target = root)
                expected = read(target: target, name: Default::ActiveFile)

                checkJournal(target: target)

                if expected
                    actual = Discovery.mounts(root: Discovery.canonical(path: target))

                    unless (actual.keys - expected.keys).empty?
                        raise ArgumentError.new(Default::RegistrationChanged)
                    end

                    expected.each do |point, id|
                        unless actual.has_key?(point)
                            raise ArgumentError.new(Default::Missing)
                        end

                        if actual[point] != id
                            raise ArgumentError.new(Default::RegistrationChanged)
                        end
                    end
                elsif target != "/" && !Discovery.mounts(root: Discovery.canonical(path: target)).has_key?("/")
                    raise ArgumentError.new(Default::NoTarget)
                end
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            def self.register(target, configuring = false)
                candidate = target.rstrip('/')

                if configuring && Default::Child.matches?(candidate)
                    unless Target.prepare(path: candidate)
                        return nil
                    end
                end

                root = Discovery.canonical(path: target)

                checkJournal(target: root)

                if proposal = read(target: root, name: Default::PendingFile)
                    if configuring && Discovery.vacant(target: root)
                        View.proposal(fields: proposal, target: root)
                        return false
                    end

                    raise ArgumentError.new("Review pending storage before registering this target")
                end

                mounts = Discovery.mounts(root: root)
                expected = read(target: root, name: Default::ActiveFile)

                if expected
                    if mounts == expected
                        return true
                    end

                    View.differences(target: root, expected: expected, actual: mounts)

                    if mounts.any? { |point, id| expected[point]? != id }
                        unless configuring && STDIN.tty? && STDOUT.tty? && root.starts_with?("/mnt/") && mounts.has_key?("/") &&
                               (expected.keys - mounts.keys).empty? && !read(target: root, name: Default::Layers)
                            raise ArgumentError.new(Default::RegistrationChanged)
                        end

                        return adopt(root: root, mounts: mounts, expected: expected)
                    end

                    unless configuring && STDIN.tty? && STDOUT.tty?
                        raise ArgumentError.new(Default::Missing)
                    end

                    if mounts.empty? && Discovery.vacant(target: root)
                        case View.recovery
                        when "2"
                            puts Core::Interface.hint(text: Default::Prepare)
                            return false
                        when "1"
                            # Continue with device and mount checks below.
                        else
                            return nil
                        end
                    end

                    unless Activation.offer(target: root, expected: expected)
                        return nil
                    end

                    verify(target: root)
                    return true
                end

                unless mounts.has_key?("/")
                    unless mounts.empty? && Dir.empty?(root)
                        raise ArgumentError.new(Default::NoTarget)
                    end

                    puts Core::Interface.hint(text: Default::NoTarget)
                    return false
                end

                adopt(root: root, mounts: mounts, expected: expected)
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            private def self.adopt(root, mounts, expected)
                if Default::FatTypes.includes?(Array(String).from_json(mounts["/"]).first)
                    raise ArgumentError.new(Default::InvalidRoot)
                end

                View.register(target: root, mounts: mounts, replacing: !expected.nil?)

                unless Ism.getUserAgreement
                    return nil
                end

                unless mounts == Discovery.mounts(root: root) && read(target: root, name: Default::ActiveFile) == expected
                    raise ArgumentError.new(Default::RegistrationChanged)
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

            def self.registration(target)
                active = read(target: target, name: Default::ActiveFile)
                layers = read(target: target, name: Default::Layers)

                Digest::SHA256.hexdigest([active, layers].to_json)
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            private def self.manageProposal(fields, target, args)
                View.proposal(fields: fields, target: target)

                unless STDIN.tty? && STDOUT.tty?
                    return false
                end

                case View.recovery(actions: Default::ProposalActions, cancel: Default::ProposalCancel)
                when Default::KeepChoice
                    Transaction.preview
                when Default::PlanChoice
                    if args.empty?
                        puts Default::ReplaceHint
                        replacement = STDIN.gets.try(&.split)

                        unless replacement && !replacement.empty?
                            return false
                        end

                        args.concat(replacement)
                    end

                    return true
                when Default::RemoveChoice
                    puts Default::DiscardScope
                    puts Default::Preserved
                    View.ask(text: Default::Discard, warning: true)

                    if Ism.getUserAgreement
                        unless pending == fields
                            raise ArgumentError.new(Default::ProposalChanged)
                        end

                        remove(target: target, name: Default::PendingFile)
                        puts Default::Removed
                    end
                end

                false
            rescue failure
                ISM::Error.propagate(failure)
            end

            def self.plan(args)
                target = root

                checkJournal(target: target)

                previous = pending

                if previous && !manageProposal(fields: previous, target: target, args: args)
                    return
                end

                if args.empty?
                    raise ArgumentError.new(Default::ChooseDisk)
                end

                disk = Discovery.select(path: args.first)
                options = args[1..]
                existing = Discovery.existingLayout?(disk: disk)
                layout = Layout.new.parse(args: options, capacity: disk["size"].as_i64, efi: Dir.exists?("/sys/firmware/efi"), replace: existing)

                if existing && !(previous && previous["identity"] == Discovery.identity(item: disk) && Layout.replacement?(fields: previous)) && !View.replacement?(disk: disk, pending: previous)
                    return
                end

                if Default::Child.matches?(target)
                    unless Target.prepare(path: target)
                        return
                    end
                end

                Transaction.check(target: target, disk: disk, layout: layout)
                View.plan(disk: disk, layout: layout, target: target)

                fields = {"path" => args.first, "identity" => Discovery.identity(item: disk), "snapshot" => Digest::SHA256.hexdigest(disk.to_json), "args" => options.to_json, "boot" => layout.boot}
                fields[Default::InitialKey] = disk.to_json
                fields[Default::Registration] = registration(target: target)
                fields[Default::Operation] = existing ? Default::Reinitialise : Default::PrepareDisk
                active = read(target: target, name: Default::ActiveFile)

                if fields == previous
                    puts "    No changes needed"
                    return
                end

                puts "    Confirmation saves the plan. The disk stays unchanged."

                if active
                    View.differences(target: target, expected: active, actual: Discovery.mounts(root: target))
                end

                if existing
                    View.ask(text: previous ? Default::Revise : Default::SaveReplacement, warning: true)
                elsif active
                    View.ask(text: Default::Replace, warning: true)
                else
                    View.ask(text: previous ? Default::Revise : Default::Confirm, warning: !previous.nil?)
                end

                if Ism.getUserAgreement
                    Validation.inspectDisk(fields: fields, phase: Default::BeforeSave) do |latest|
                        Validation.proposal(expected: previous)
                        Validation.registration(target: target, fields: fields)
                        Validation.vacant(target: target)
                        Validation.compare(expected: disk, detected: latest, fields: fields)
                    end

                    save(target: target, name: Default::PendingFile, fields: fields)
                    puts "\n    #{Core::Interface.hint(text: Default::Pending)}"
                end
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end
        end
    end
end
