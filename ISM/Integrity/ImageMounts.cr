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

    def self.imageMissing : String?
        missing = nil

        Default::ImageTools.each do |tool|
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

    def self.imageAvailable?
        Default::ImageTools.all? do |tool|
            Default::ImageBins.any? { |directory| File::Info.executable?(path: File.join(directory, tool)) }
        end && File.exists?(Default::ImageNamespace) && File.exists?(Core::Linux::LoopDevice::Default::Control)
    rescue failure
        ISM::Error.propagate(failure)
    end

    def self.imagePreflight
        settings = Ism.buildSettings

        if settings.dependencyIntegrity == Core::Security::Policy::Default::Off
            return false
        end

        decision = Ism.dependencyDecision(settings: settings)

        if decision.selected.name == Core::Security::Policy::Default::Copy
            return false
        end

        Core::Security.runAsSuperUser(propagate: true) do
            Default::ImageTools.each { |tool| imageTool(tool: tool) }
            true
        end
    rescue failure
        ISM::Error.propagate(failure)
    end

    # A mount namespace belongs to an OS thread. Keep the entire manager loop
    # on one thread, including waits for the task and external helpers.
    def self.withImages(&block : ImageSession? ->)
        unless imagePreflight || Ism.buildSettings.filesystemIsolation != Core::Security::Policy::Default::Off
            block.call(nil)
            return
        end

        {% if !flag?(:without_mt) && !flag?(:preview_mt) || flag?(:execution_context) %}
            worker = Fiber::ExecutionContext::Isolated.new(name: Default::ImageCache) do
                imageTransaction(&block)
            end

            worker.wait
        {% elsif flag?(:without_mt) %}
            imageTransaction(&block)
        {% else %}
            raise IO::Error.new(Default::ImageFailure % Default::ImageNamespace)
        {% end %}
    rescue failure
        ISM::Error.propagate(failure)
    end

    private def self.imageTransaction(&block : ImageSession? ->)
        session = imageSession
        original = nil

        begin
            block.call(session)
        rescue error
            original = error
            raise error
        ensure
            begin
                closeImages(session: session)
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

    private def self.imageSession
        session = ImageSession.new

        Core::Security.runAsSuperUser(propagate: true) do
            unless imagePreflight
                session.workspace = protectedDirectory(path: File.join(Default::ImageRuntime, Random::Secure.hex(12)), create: true)
                next
            end

            previous = File.open(filename: Default::ImageNamespace)

            unless LibC.ismUnshare(Default::MountNamespace) == 0
                previous.close
                raise IO::Error.new(Default::ImageFailure % "#{Default::ImageNamespace} #{Errno.value}")
            end

            session.namespace = previous
            imageCommand(tool: Default::MountTool, arguments: ["-n", "--make-rprivate", "/"])

            directory = File.join(Default::ImageRuntime, Random::Secure.hex(12))

            session.workspace = protectedDirectory(path: directory, create: true)
        end

        session
    rescue failure
        if session
            begin
                closeImages(session: session)
            rescue cleanup
                ISM::Log.event(kind: Default::ImageFailureContext, status: ISM::Log::Default::Failed, detail: cleanup.class.name)
            end
        end

        ISM::Error.propagate(failure)
    end

    private def self.mapImage(session, cache, key)
        directory = File.join(cache, key)
        previous = session.layers[directory]?

        withVerifiedImage(cache: cache, key: key, previous: previous) do |device, number, body, blocks, hash, salt|
            if previous
                previous.name
            else
                layer = mountImage(session: session, device: device, blocks: blocks, hash: hash, salt: salt)

                session.layers[directory] = ImageSession::Layer.new(name: layer, number: number, manifest: body)
                layer
            end
        end
    rescue failure
        ISM::Error.propagate(failure)
    end

    private def self.mountImage(session, device, blocks, hash, salt)
        name = Default::ImagePrefix + Random::Secure.hex(12)
        table = "0 #{blocks * Default::ImageSectors} verity 1 #{device} #{device} #{Default::ImageBlock} #{Default::ImageBlock} #{blocks} #{blocks + 1} #{Default::ImageAlgorithm} #{hash} #{salt}"

        imageCommand(tool: Default::Mapper, arguments: ["create", name, "--noudevsync", "--readonly", "--table", table])

        remove = {Default::Mapper, ["remove", "--noudevsync", "--deferred", name]}

        session.cleanup << remove

        minor = imageCommand(tool: Default::Mapper, arguments: ["info", "-c", "--noheadings", "-o", "minor", name])

        unless Default::ImageMinor.matches?(minor)
            raise IO::Error.new(Default::Invalid % name)
        end

        layer = session.layers.size.to_s
        mount = File.join(session.workspace, layer)

        Dir.mkdir(path: mount)
        imageCommand(tool: Default::MountTool, arguments: ["-i", "-n", "-t", "erofs", "-o", Default::ImageOptions, Default::ImageDevice + minor, mount])

        session.cleanup << {Default::UnmountTool, ["-i", "-n", mount]}

        # Schedule kernel teardown while the mount still pins both devices.
        # A worker exit will then release them with the private namespace.
        imageCommand(tool: remove[0], arguments: remove[1])
        session.cleanup.delete(remove)

        layer
    rescue failure
        ISM::Error.propagate(failure)
    end

    def self.releaseView(session : ImageSession)
        if path = session.view
            Core::Security.runAsSuperUser(propagate: true) do
                if session.namespace
                    imageCommand(tool: Default::UnmountTool, arguments: ["-i", "-n", path])
                else
                    FileUtils.rm_r(path: path)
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

    def self.prepareImages(session : ImageSession, consumer : Package, direct : Array(Package), indirect : Array(Package))
        Core::Security.runAsSuperUser(propagate: true) do
            releaseView(session: session)

            scratch = File.join(session.workspace, Default::ImageSource)

            Dir.mkdir_p(path: scratch)

            sets = selections(consumer: consumer, direct: direct, indirect: indirect, workspace: scratch)

            if sets.empty?
                return nil
            end

            unless session.namespace
                directory = File.join(session.workspace, Default::ImageView)

                Dir.mkdir(path: directory, mode: 0o755)
                materialise(tree: directory, entries: sets.flat_map(&.[1]))
                File.chmod(path: directory, permissions: 0o555)
                session.view = directory
                return
            end

            cache = cacheDirectory(session: session)
            layers = Array(String).new

            imageGroups(sets: sets).each do |group|
                key = Digest::SHA256.hexdigest(Default::MountPoints.join + group.map(&.[0]).join)
                directory = File.join(cache, key)

                unless Dir.exists?(directory)
                    entries = group.flat_map(&.[1])

                    pruneImages(session: session, cache: cache)
                    createImage(session: session, cache: cache, key: key, entries: entries)
                end

                layers << mapImage(session: session, cache: cache, key: key)
            end

            pruneImages(session: session, cache: cache)

            view = File.join(session.workspace, Default::ImageView)

            Dir.mkdir_p(path: view)

            if layers.size == 1
                imageCommand(tool: Default::MountTool, arguments: ["-i", "-n", "--bind", File.join(session.workspace, layers.first), view])
            else
                options = Default::ImageOptions + ",lowerdir=" + layers.join(':')

                if options.bytesize >= Default::ImageBlock
                    raise IO::Error.new(Default::ImageFailure % Default::ImageView)
                end

                imageCommand(tool: Default::MountTool, arguments: ["-i", "-n", "-t", "overlay", "-o", options, "overlay", view], directory: session.workspace)
            end

            session.view = view
        end
    rescue failure
        ISM::Error.propagate(failure)
    end

    private def self.closeImages(session : ImageSession)
        Core::Security.runAsSuperUser(propagate: true) do
            fault = nil

            begin
                releaseView(session: session)
            rescue error
                fault = error
            end

            session.cleanup.reverse_each do |tool, arguments|
                begin
                    imageCommand(tool: tool, arguments: arguments)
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

            session.locks.each_key { |cache| pruneImages(session: session, cache: cache) }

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
