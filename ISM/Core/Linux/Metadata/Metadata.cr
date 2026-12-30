module ISM::Core::Linux::Metadata

    # Resolve once from host library directories. A broken installation is fatal.
    def self.library(name : String)
        Default::Directories.each do |directory|
            path = File.join(directory, name)

            if File.info?(path: path, follow_symlinks: false)
                handle = LibC.dlopen(file: path, mode: LibC::RTLD_NOW | LibC::RTLD_LOCAL)

                if handle.null?
                    raise IO::Error.new(Default::Unavailable % path)
                end

                return handle
            end
        end

        Pointer(Void).null
    rescue failure
        ISM::Error.propagate(failure)
    end

    def self.symbol(handle, name)
        pointer = LibC.dlsym(handle: handle, name: name)

        if pointer.null?
            raise IO::Error.new(Default::Unavailable % name)
        end

        pointer
    rescue failure
        ISM::Error.propagate(failure)
    end

    def self.withFile(path : String, &)
        before = File.info(path: path, follow_symlinks: false)

        unless (before.file? || before.directory?) && File.realpath(path) == path
            raise IO::Error.new(Default::Failure % path)
        end

        fd = LibC.open(path, Default::ReadFlags)

        if fd.negative?
            raise IO::Error.from_errno(Default::Failure % path)
        end

        begin
            file = IO::FileDescriptor.new(fd: fd, close_on_finalize: false)

            unless before.same_file?(file.info)
                raise IO::Error.new(Default::Failure % path)
            end

            yield fd

            unless before.same_file?(File.info(path: path, follow_symlinks: false))
                raise IO::Error.new(Default::Failure % path)
            end
        ensure
            LibC.close(fd)
        end
    rescue failure
        ISM::Error.propagate(failure)
    end
end
