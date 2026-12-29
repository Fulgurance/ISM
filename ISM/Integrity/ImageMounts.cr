module ISM::Integrity

    private def self.imageTool(tool)
        unless Default::ImageTools.includes?(tool)
            raise IO::Error.new(Default::Unsafe % tool)
        end

        Default::ImageBins.each do |directory|
            path = File.join(directory, tool)

            if File.info?(path)
                canonical = File.realpath(path)
                info = File.info(canonical)

                protectedDirectory(path: File.dirname(canonical))

                if info.file? && info.permissions.value & 0o111 != 0 && info.owner_id == "0" && info.permissions.value & 0o022 == 0
                    return canonical
                end
            end
        end

        raise IO::Error.new(Default::ImageFailure % tool)
    rescue failure
        ISM::Error.propagate(failure)
    end

    private def self.imageCommand(tool, arguments, directory = "/")
        output = IO::Memory.new
        errors = IO::Memory.new
        status = ISM::Log.run(command: imageTool(tool: tool), args: arguments, env: Default::ImageEnvironment,
            clear_env: true, chdir: directory, output: output, error: errors)

        unless status.success?
            raise IO::Error.new(Default::ImageFailure % "#{tool} #{status} #{errors.to_s.strip}")
        end

        output.to_s.strip
    rescue failure
        ISM::Error.propagate(failure)
    end

    def self.builderMissing(format) : String?
        tool = DependencyIntegrity.builder(format: format)

        if Default::ImageBins.any? { |directory| File.info?(path: File.join(directory, tool), follow_symlinks: false) }
            imageTool(tool: tool)
            return nil
        end

        Core::Security::Policy::Default::MissingTool % tool
    rescue failure
        ISM::Error.propagate(failure)
    end

    def self.imageMissing(method) : String?
        missing = nil

        DependencyIntegrity.tools(method: method).each do |tool|
            present = Default::ImageBins.any? do |directory|
                begin
                    File.info(path: File.join(directory, tool), follow_symlinks: false)
                    true
                rescue File::NotFoundError
                    false
                end
            end

            if present
                imageTool(tool: tool)
            else
                missing ||= Core::Security::Policy::Default::MissingTool % tool
            end
        end

        if missing
            return missing
        end

        unless File.exists?(Default::ImageNamespace)
            return Default::ImageNamespace
        end

        nil
    rescue failure
        ISM::Error.propagate(failure)
    end

    def self.dependencyPreflight
        settings = Ism.buildSettings

        if settings.dependencyIntegrity == Core::Security::Policy::Default::Off
            return false
        end

        decision = Ism.dependencyDecision(settings: settings)

        if decision.selected.name == Core::Security::Policy::Default::Copy
            return false
        end

        Core::Security.runAsSuperUser(propagate: true) do
            DependencyIntegrity.tools(method: decision.selected.name).each { |tool| imageTool(tool: tool) }
            true
        end
    rescue failure
        ISM::Error.propagate(failure)
    end

    # A mount namespace belongs to an OS thread. Keep the entire manager loop
    # on one thread, including waits for the task and external helpers.
    def self.withDependencySession(&block : DependencySession? ->)
        Ism.resetDependencyDecision

        unless dependencyPreflight || Ism.buildSettings.filesystemIsolation != Core::Security::Policy::Default::Off
            block.call(nil)
            return
        end

        {% if !flag?(:without_mt) && !flag?(:preview_mt) || flag?(:execution_context) %}
            worker = Fiber::ExecutionContext::Isolated.new(name: Default::ImageCache) do
                dependencyTransaction(&block)
            end

            worker.wait
        {% elsif flag?(:without_mt) %}
            dependencyTransaction(&block)
        {% else %}
            raise IO::Error.new(Default::ImageFailure % Default::ImageNamespace)
        {% end %}
    rescue failure
        ISM::Error.propagate(failure)
    end

    private def self.dependencyTransaction(&block : DependencySession? ->)
        session = dependencySession
        original = nil

        begin
            block.call(session)
        rescue error
            original = error
            raise error
        ensure
            begin
                closeDependencySession(session: session)
            rescue cleanup
                if original
                    ISM::Log.event(kind: Default::ImageFailureContext, status: ISM::Log::Default::Failed, detail: cleanup.class.name)
                else
                    raise cleanup
                end
            end
        end
    rescue failure
        ISM::Error.propagate(failure)
    end

    private def self.dependencySession
        session = DependencySession.new

        Core::Security.runAsSuperUser(propagate: true) do
            unless dependencyPreflight
                session.attachment = ""
                session.implementation = Core::Security::Policy::Default::Copy
                session.workspace = protectedDirectory(path: File.join(Default::ImageRuntime, Random::Secure.hex(12)), create: true)

                next
            end

            previous = File.open(filename: Default::ImageNamespace)

            unless LibC.ismUnshare(Default::MountNamespace) == 0
                previous.close
                raise IO::Error.new(Default::ImageFailure % "#{Default::ImageNamespace} #{Errno.value}")
            end

            session.namespace = previous
            Core::Linux::Mount.privateTree

            directory = File.join(Default::ImageRuntime, Random::Secure.hex(12))

            session.workspace = protectedDirectory(path: directory, create: true)
        end

        session
    rescue failure
        if session
            begin
                closeDependencySession(session: session)
            rescue cleanup
                ISM::Log.event(kind: Default::ImageFailureContext, status: ISM::Log::Default::Failed, detail: cleanup.class.name)
            end
        end

        ISM::Error.propagate(failure)
    end

    private def self.mapImage(session, cache, key, preparing = false)
        directory = File.join(cache, key)
        previous = session.layers[directory]?

        if previous && previous.attachment != session.attachment
            path = File.join(session.workspace, previous.name)

            Core::Linux::Mount.release(path: path)
            session.cleanup.delete({Default::UnmountTool, [path]})
            Dir.delete(path: path)
            session.layers.delete(directory)

            previous = nil
        end

        withVerifiedImage(session: session, cache: cache, key: key, previous: previous, preparing: preparing) do |device, number, body, blocks, hash, salt|
            if previous
                previous.name
            else
                layer = mountImage(session: session, device: device, blocks: blocks, hash: hash, salt: salt)

                session.layers[directory] = DependencySession::Layer.new(name: layer, number: number, manifest: body, attachment: session.attachment)
                layer
            end
        end
    rescue failure
        ISM::Error.propagate(failure)
    end

    private def self.mountImage(session, device, blocks, hash, salt)
        source = device

        if session.implementation == Core::Security::Policy::Default::Verity
            source, remove = DependencyIntegrity::DmVerity.mapping(session: session, device: device,
                blocks: blocks, hash: hash, salt: salt) do |arguments|
                imageCommand(tool: Default::Mapper, arguments: arguments)
            end
        end

        layer = (session.serial += 1).to_s
        mount = File.join(session.workspace, layer)

        Dir.mkdir(path: mount)
        Core::Linux::Mount.image(source: source, path: mount, squash: session.format == Core::Security::Policy::Default::Squash)

        session.cleanup << {Default::UnmountTool, [mount]}

        # Schedule kernel teardown while the mount still pins both devices.
        # A worker exit will then release them with the private namespace.
        if remove
            imageCommand(tool: remove[0], arguments: remove[1])
            session.cleanup.delete(remove)
        end

        layer
    rescue failure
        ISM::Error.propagate(failure)
    end

    private def self.protectCopy(session, tree, enabled)
        paths = inventoryPaths(tree: tree, mount: cacheMount(path: tree))

        unless enabled
            paths.reverse!
        end

        paths.each do |path|
            info = File.info(path: path, follow_symlinks: false)

            unless info.symlink?
                File.open(filename: path) do |file|
                    unless file.info.same_file?(info)
                        raise IO::Error.new(Default::Unsafe % path)
                    end

                    identity = stamp(path: path)
                    node = {identity[0].to_u64, identity[1].to_u64}

                    if enabled
                        session.sealedNodes << node
                    elsif !session.sealedNodes.includes?(node)
                        raise IO::Error.new(Default::Unsafe % path)
                    end

                    Core::Linux::Immutable.change(file: file, enabled: enabled)
                end
            end
        end
    rescue failure
        ISM::Error.propagate(failure)
    end

    def self.releaseView(session : DependencySession)
        if path = session.view
            Core::Security.runAsSuperUser(propagate: true) do
                if session.container
                    begin
                        stopFuse(session: session)
                    ensure
                        session.container.try(&.close)
                        session.container = nil
                        session.copyEntries.clear
                        session.fuseBody = String.new
                        session.leaves = Bytes.empty
                    end
                elsif session.implementation != Core::Security::Policy::Default::Copy
                    Core::Linux::Mount.release(path: path)
                else
                    begin
                        verifyProjection(tree: path, entries: session.copyEntries, immutable: session.immutableCopy)
                    ensure
                        if session.immutableCopy
                            protectCopy(session: session, tree: path, enabled: false)
                        end

                        FileUtils.rm_r(path: path)
                        session.copyEntries.clear
                        session.sealedNodes.clear
                        session.view = nil
                        session.immutableCopy = false
                    end
                end

                session.view = nil
            end
        end
    rescue failure
        ISM::Error.propagate(failure)
    end

    private def self.imageGroups(sets)
        width = (sets.size - 1) // Default::ImageLayers + 1

        sets.each_slice(width).to_a
    rescue failure
        ISM::Error.propagate(failure)
    end

    def self.prepareDependencyView(session : DependencySession, consumer : Package, direct : Array(Package), indirect : Array(Package))
        Core::Security.runAsSuperUser(propagate: true) do
            releaseView(session: session)

            scratch = File.join(session.workspace, Default::ImageSource)

            Dir.mkdir_p(path: scratch)

            sets = selections(consumer: consumer, direct: direct, indirect: indirect, workspace: scratch)

            if sets.empty?
                return nil
            end

            # Resolve only at a build boundary, after releasing the previous view.
            if session.namespace && session.implementation != Core::Security::Policy::Default::Copy
                cache = cacheDirectory(session: session)
                settings = Ism.buildSettings
                acl = sets.any? do |_, entries|
                    entries.any? { |entry| entry.attributes.split(',').any? { |field| Default::AccessRules.any? { |prefix| field.starts_with?(prefix) } } }
                end
                attributes = sets.any? { |_, entries| entries.any? { |entry| !entry.attributes.empty? } }
                decision = Ism.dependencyDecision(settings: settings, cache: cache, acl: acl, attributes: attributes)
                session.format = decision.format
                session.implementation = decision.selected.name
                session.attachment = decision.attachment
                session.preverify = settings.dependencyPreverification != Core::Security::Policy::Default::Off
            end

            if session.implementation == Core::Security::Policy::Default::Copy
                entries = sets.flat_map(&.[1])
                reserve = entries.sum(0_i64) do |entry|
                    size = if entry.kind == File::Type::File.to_s && (entry.hardLink.empty? || entry.hardLink == entry.path)
                               File.size(File.join(root, entry.path.lchop('/')))
                           else
                               0_i64
                           end

                    size + Default::ImageBlock
                end
                available = Core::Linux::Filesystem.capacity(path: session.workspace).available

                if reserve > available
                    raise IO::Error.new(Default::ImageSpace % {session.workspace, reserve, available, reserve - available})
                end

                DependencyIntegrity::VerifiedCopy.prepare(session: session, entries: entries) do |directory, resources|
                    materialise(tree: directory, entries: resources)
                end

                if session.immutableCopy
                    protectCopy(session: session, tree: session.view.not_nil!, enabled: true)
                end

                verifyProjection(tree: session.view.not_nil!, entries: session.copyEntries, immutable: session.immutableCopy)
                return
            end

            unless cache
                raise IO::Error.new(Default::ImageUnavailable)
            end

            if session.implementation == Core::Security::Policy::Default::Fuse
                prepareFuse(session: session, cache: cache, sets: sets)
                return
            end

            if session.implementation == Core::Security::Policy::Default::FsFiles
                prepareFiles(session: session, cache: cache, sets: sets)
                return
            end

            layers = Array(String).new

            imageGroups(sets: sets).each do |group|
                digest = Digest::SHA256.hexdigest(session.implementation + session.format + Default::MountPoints.join + group.map(&.[0]).join)
                key = session.implementation == Core::Security::Policy::Default::FsImage ? Default::FsImagePrefix + digest : digest
                directory = File.join(cache, key)

                if session.layers.has_key?(directory) || File.info?(path: directory, follow_symlinks: false)
                    layer = mapImage(session: session, cache: cache, key: key)

                    verifyProjection(tree: File.join(session.workspace, layer), entries: group.flat_map(&.[1]), scan: false)
                    layers << layer
                else
                    entries = group.flat_map(&.[1])

                    pruneDependencyCache(session: session, cache: cache)
                    layers << createImage(session: session, cache: cache, key: key, entries: entries)
                end
            end

            pruneDependencyCache(session: session, cache: cache)

            view = File.join(session.workspace, Default::ImageView)

            Dir.mkdir_p(path: view)

            if layers.size == 1
                Core::Linux::Mount.bind(source: File.join(session.workspace, layers.first), path: view, squash: session.format == Core::Security::Policy::Default::Squash)
            else
                Core::Linux::Filesystem.mountOverlay(workspace: session.workspace, view: view, layers: layers)
            end

            session.view = view

            if layers.size > 1
                verifyProjection(tree: view, entries: sets.flat_map(&.[1]), scan: false)
            end
        end
    rescue failure
        ISM::Error.propagate(failure)
    end

    private def self.closeDependencySession(session : DependencySession)
        Core::Security.runAsSuperUser(propagate: true) do
            fault = nil

            begin
                releaseView(session: session)
            rescue error
                fault = error
            end

            session.cleanup.reverse_each do |tool, arguments|
                begin
                    if tool == Default::UnmountTool
                        Core::Linux::Mount.release(path: arguments.last)
                    else
                        imageCommand(tool: tool, arguments: arguments)
                    end
                rescue error
                    fault ||= error
                end
            end

            if previous = session.namespace
                unless LibC.ismUnshare(Default::PrivateFileSystem) == 0 && LibC.ismSetns(previous.fd, Default::MountNamespace) == 0
                    raise IO::Error.new(Default::ImageFailure % "#{Default::ImageNamespace} #{Errno.value}")
                end

                previous.close
                session.namespace = nil
            end

            unless session.workspace.empty?
                FileUtils.rm_r(path: session.workspace)
            end

            session.layers.clear

            session.locks.each_key { |cache| pruneDependencyCache(session: session, cache: cache) }

            if problem = fault
                raise problem
            end
        end
    rescue failure
        ISM::Error.propagate(failure)
    ensure
        session.locks.each_value(&.close)
    end
end
