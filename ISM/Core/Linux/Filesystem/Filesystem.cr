module ISM::Core::Linux::Filesystem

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

    # Walk from / without following links. Never change an existing directory's mode.
    def self.createMountDirectory(path : String, mode : UInt32)
        if !path.starts_with?("/") || path == "/" || path.includes?('\0') || File.expand_path(path: path) != path
            raise ArgumentError.new(Default::DirectoryFailure % path)
        end

        parts = path.lchop("/").split('/')
        leaf = parts.pop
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
        ensure
            parent.close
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
