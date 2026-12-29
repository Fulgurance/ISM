module ISM::Core::Linux::Filesystem

    # The caller owns a private mount namespace and filesystem context.
    # Use compact relative layer names even when there are hundreds of images.
    def self.mountOverlay(workspace, view, layers)
        options = Default::LowerDirectories + layers.join(':')

        unless layers.size > 1 && layers.all? { |layer| Default::LayerName.matches?(layer) } &&
               options.bytesize < Default::MountDataLimit && File.dirname(view) == workspace
            raise ArgumentError.new(Default::DirectoryFailure % view)
        end

        Dir.cd(path: workspace) do
            if LibC.ismMount(source: Default::Overlay, target: view, filesystem: Default::Overlay,
                flags: Default::ReadOnlyLayers, options: options).negative?
                raise IO::Error.from_errno(Default::DirectoryFailure % view)
            end
        end
    rescue failure
        ISM::Error.propagate(failure)
    end

    record Capacity, total : Int64, available : Int64

    private def self.directory(parent : Int32, name : String)
        fd = LibC.openat(parent, name, Default::DirectoryFlags)

        if fd.negative?
            raise IO::Error.from_errno(Default::DirectoryFailure % name)
        end

        IO::FileDescriptor.new(fd: fd)
    rescue failure
        ISM::Error.propagate(failure)
    end

    # Pin each path component without following links.
    def self.withOwnedDirectory(path : String, &)
        if !path.starts_with?("/") || path.includes?('\0') || File.expand_path(path: path) != path
            raise ArgumentError.new(Default::DirectoryFailure % path)
        end

        parts = path.split('/', remove_empty: true)
        parent = directory(parent: Default::CurrentDirectory, name: "/")

        begin
            parts.each do |part|
                previous = parent
                parent = directory(parent: previous.fd, name: part)
                previous.close
            end

            info = parent.info

            if info.owner_id != LibC.geteuid.to_s || (info.permissions.value & 0o022) != 0
                raise IO::Error.new(Default::DirectoryFailure % path)
            end

            yield parent
        ensure
            parent.close
        end
    rescue failure
        ISM::Error.propagate(failure)
    end

    def self.createMountDirectory(path : String, mode : UInt32)
        if path == "/" || path.includes?('\0') || File.expand_path(path: path) != path
            raise ArgumentError.new(Default::DirectoryFailure % path)
        end

        leaf = File.basename(path)

        withOwnedDirectory(path: File.dirname(path)) do |parent|
            if LibC.makeDirectoryAt(directory: parent.fd, path: leaf, mode: Default::PrivateMode).negative?
                raise IO::Error.from_errno(Default::DirectoryFailure % path)
            end

            child = directory(parent: parent.fd, name: leaf)

            begin
                if LibC.fchmod(fd: child.fd, mode: mode).negative?
                    raise IO::Error.from_errno(Default::DirectoryFailure % path)
                end
            ensure
                child.close
            end
        end
    rescue failure
        ISM::Error.propagate(failure)
    end

    def self.capacity(path : String) : Capacity
        {% unless flag?(:linux) && flag?(:bits64) %}
            {% raise "Native capacity checks require 64-bit Linux" %}
        {% end %}

        if LibC.linuxVolume(path: path, info: out info).negative?
            raise IO::Error.from_errno(Default::CapacityFailure % path)
        end

        unit = info.fragmentSize.zero? ? info.blockSize : info.fragmentSize

        if unit.zero? || info.availableBlocks > info.blocks
            raise IO::Error.new(Default::CapacityFailure % path)
        end

        Capacity.new(total: (info.blocks * unit).to_i64, available: (info.availableBlocks * unit).to_i64)
    rescue failure
        ISM::Error.propagate(failure)
    end
end
