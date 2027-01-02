module ISM::Integrity

    def self.guard(staged, files)
        if File.symlink?(staged)
            raise IO::Error.new(Default::Unsafe % staged)
        end

        files.each do |path|
            info = File.info(path: path, follow_symlinks: false)

            unless info.file? || info.directory? || info.symlink?
                raise IO::Error.new(Default::Unsafe % path)
            end

            if !info.symlink? && (info.permissions.value & 0o6000) != 0
                raise IO::Error.new(Default::Unsafe % path)
            end
        end

        [Default::State, Path::InstalledSoftwaresDirectory, Core::TaskWorkspace::Default::Base,
         Core::Security::Policy::Default::Directory].each do |relative|
            reserved = File.join(staged, relative).rstrip('/')

            if files.any? { |path| path == reserved || path.starts_with?(reserved + "/") }
                raise IO::Error.new(Default::Protected)
            end
        end
    rescue failure
        ISM::Error.propagate(failure)
    end

    private def self.signingDirectory(directory)
        nextKey = File.join(directory, Default::Handoff)

        if File.directory?(nextKey)
            return protectedDirectory(path: nextKey)
        end

        directory
    rescue failure
        ISM::Error.propagate(failure)
    end

    private def self.stage(directory)
        if directory == native || signingDirectory(directory: directory) != directory
            return Default::PermanentStage
        end

        state = File.join(directory, Default::Stage)

        File.file?(state) ? read(path: state) : Default::TemporaryStage
    rescue failure
        ISM::Error.propagate(failure)
    end

    private def self.beginHandoff(directory)
        prepared = File.join(directory, Default::Handoff)

        unless File.directory?(prepared)
            createIdentity(directory: prepared)
        end
    rescue failure
        ISM::Error.propagate(failure)
    end

    private def self.resumeHandoff(directory)
        entries = Array(String).from_json(read(path: File.join(directory, Default::Transfer)))

        beginHandoff(directory: directory)

        entries.each do |package|
            path = File.join(root, Path::InstalledSoftwaresDirectory, package, Filename::Information)

            unless identity(path: path) == package
                raise IO::Error.new(Default::Untrusted % package)
            end

            item = Package.loadConfiguration(path: path)

            publish(software: item, preserveInformation: true)
        end

        finishHandoff(directory: directory)
    rescue failure
        ISM::Error.propagate(failure)
    end

    private def self.finishHandoff(directory)
        signer = signingDirectory(directory: directory)
        destination = File.dirname(native)
        incoming = File.join(destination, Default::Handoff)

        protectedDirectory(path: destination, create: true)
        protectedDirectory(path: incoming, create: true)
        protectedDirectory(path: File.join(incoming, Default::Heads), create: true)

        secret = seed(directory: signer)

        secret.access { |bytes| atomic(path: File.join(incoming, Default::Key), data: bytes) }
        secret.close
        atomic(path: File.join(incoming, Default::Public), data: read(path: File.join(signer, Default::Public)))

        unless Signing.publicKey(seed: seed(directory: incoming)).hexstring == read(path: File.join(incoming, Default::Public))
            raise IO::Error.new(Default::Secret)
        end

        objects = File.join(directory, Default::Objects)

        if File.directory?(objects)
            Dir.each_child(objects) do |id|
                if !id.starts_with?(Default::Temporary)
                    retain(directory: incoming, data: object(directory: directory, digest: id))
                end
            end
        end

        Dir.each_child(File.join(directory, Default::Heads)) do |id|
            source = File.join(directory, Default::Heads, id)

            atomic(path: File.join(incoming, Default::Heads, id), data: read(path: source))
        end

        transferKernels(directory: directory, incoming: incoming)
        File.rename(old_filename: incoming, new_filename: native)
        syncDirectory(directory: destination)
        File.delete(path: File.join(signer, Default::Key))
        File.delete(path: File.join(directory, Default::Key))
        File.delete(path: File.join(directory, Default::Transfer))
        syncDirectory(directory: directory)
    rescue failure
        ISM::Error.propagate(failure)
    ensure
        secret.try(&.close)
    end

    @@verifiedStage : Tuple(String, String)? = nil

    def self.advance(softwares, stage, transition = false, finish = false)
        ticket = @@verifiedStage
        @@verifiedStage = nil

        if (transition || finish) && ticket != {root, stage}
            raise IO::Error.new(Default::Transition)
        end

        Storage::Registry.verify
        checkInventory(softwares: softwares)

        stages = Software::Publication::Default::Stages
        directory = Core::Security.runAsSuperUser(propagate: true) do
            current = vault(create: softwares.empty?)
            previous = self.stage(directory: current)
            allowed = [Default::TemporaryStage] + stages
            position = allowed.index(stage) || raise IO::Error.new(Default::Transition)

            unless position > 0 && (previous == allowed[position - 1] || previous == stage ||
                                   (stage == stages.last && previous == Default::PermanentStage))
                raise IO::Error.new(Default::Transition)
            end

            if finish && (stage != stages.last || (previous != stage && previous != Default::PermanentStage))
                raise IO::Error.new(Default::Transition)
            end

            current
        end

        metadataChange = transition && directory != native && stage != stages.first

        verified = softwares.map do |software|
            item = Package.loadConfiguration(path: software.installedFilePath)
            problems = differences(software: item, metadata: !metadataChange)

            unless problems.empty?
                raise IO::Error.new(Default::Changed % problems.first)
            end

            item
        end

        if !transition && !finish
            @@verifiedStage = {root, stage}
            return
        end

        if directory == native
            return
        end

        Core::Security.runAsSuperUser(propagate: true) do
            if finish
                entries = verified.map { |item| identity(path: item.installedFilePath) }

                atomic(path: File.join(directory, Default::Transfer), data: entries.to_json)
                beginHandoff(directory: directory)
            else
                atomic(path: File.join(directory, Default::Stage), data: stage)
            end
        end

        verified.each_with_index do |item, index|
            publish(software: item, transition: metadataChange, preserveInformation: true)
            softwares[index].installedFiles = item.installedFiles
        end

        if finish
            Core::Security.runAsSuperUser(propagate: true) do
                finishHandoff(directory: directory)
            end
        end
    rescue failure
        ISM::Error.propagate(failure)
    end
end
