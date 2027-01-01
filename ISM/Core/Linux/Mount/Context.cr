module ISM::Core::Linux::Mount

    # Walk each directory without following symlinks, including intermediate components.
    def self.directory(path, &)
        unless path.starts_with?("/") && !path.includes?('\0') && File.expand_path(path: path) == path
            raise IO::Error.new(D::Unsafe % path)
        end

        fd = LibC.open(D::Root, D::Directory)

        if fd.negative?
            raise IO::Error.from_errno(D::Unsafe % path)
        end

        begin
            path.split('/', remove_empty: true).each do |component|
                child = LibC.openat(fd, component, D::Directory)

                if child.negative?
                    raise IO::Error.from_errno(D::Unsafe % path)
                end

                LibC.close(fd)
                fd = child
            end

            yield fd
        ensure
            LibC.close(fd)
        end
    rescue failure
        ISM::Error.propagate(failure)
    end

    def self.context(kind, &)
        unless D::Methods.includes?(kind)
            raise IO::Error.new(D::Unsafe % kind)
        end

        context = LibC.syscall(D::Open, kind.to_unsafe, D::CloseOnExec).to_i

        if context.negative?
            raise IO::Error.from_errno(D::Missing % kind)
        end

        begin
            yield context
        ensure
            LibC.close(context)
        end
    rescue failure
        ISM::Error.propagate(failure)
    end

    private def self.create(kind, source, options, attributes)
        context(kind: kind) do |context|
            if LibC.syscall(D::Configure, context, D::SetString, D::Source.to_unsafe, source.to_unsafe, 0).negative?
                raise IO::Error.from_errno(D::Unsafe % source)
            end

            unless options.empty? || options == "defaults"
                unless D::Options[kind]? == options
                    raise IO::Error.new(D::Unsafe % kind)
                end

                options.split(',').each do |pair|
                    key, value = pair.split('=', 2)

                    if LibC.syscall(D::Configure, context, D::SetString, key.to_unsafe, value.to_unsafe, 0).negative?
                        raise IO::Error.from_errno(D::Unsafe % source)
                    end
                end
            end

            empty = Pointer(Void).null

            if LibC.syscall(D::Configure, context, D::Create, empty, empty, 0).negative?
                raise IO::Error.from_errno(D::Unsafe % source)
            end

            LibC.syscall(D::Mount, context, D::CloseOnExec, attributes).to_i
        end
    rescue failure
        ISM::Error.propagate(failure)
    end

    private def self.makePrivate(fd, path, flags)
        attributes = StaticArray[0_u64, 0_u64, D::Private, 0_u64]

        if LibC.syscall(D::Attributes, fd, path.to_unsafe, flags, attributes.to_unsafe, sizeof(typeof(attributes))).negative?
            raise IO::Error.from_errno(D::Missing % path)
        end
    rescue failure
        ISM::Error.propagate(failure)
    end

    def self.enter
        if LibC.ismUnshare(D::NamespaceFlag).negative?
            raise IO::Error.from_errno(D::Missing % D::Namespace)
        end

        makePrivate(fd: D::CurrentDirectory, path: D::Root, flags: D::Recursive)
    rescue failure
        ISM::Error.propagate(failure)
    end

    # Namespace membership is thread-local. Keep the coordinator on one OS thread across waits.
    def self.transaction(root, &block : ->)
        if root == D::Root
            block.call
            return
        end

        {% if !flag?(:without_mt) && !flag?(:preview_mt) || flag?(:execution_context) %}
            worker = Fiber::ExecutionContext::Isolated.new(name: D::Isolation) do
                isolated do
                    ISM::Log.event(kind: D::Event, status: D::Isolation, detail: root)
                    block.call
                end
            end

            worker.wait
        {% elsif flag?(:without_mt) %}
            isolated { block.call }
        {% else %}
            raise IO::Error.new(D::Missing % D::Namespace)
        {% end %}
    rescue failure
        ISM::Error.propagate(failure)
    end

    def self.isolated(&)
        previous = Security.runAsSuperUser(propagate: true) { descriptor(path: D::Namespace) }

        begin
            Security.runAsSuperUser(propagate: true) { enter }
            yield
        ensure
            Security.runAsSuperUser(propagate: true) do
                unless LibC.ismUnshare(D::UnshareFiles) == 0 && LibC.ismSetns(previous.fd, D::NamespaceFlag) == 0
                    raise IO::Error.from_errno(D::Missing % D::Namespace)
                end
            end
        end
    rescue failure
        ISM::Error.propagate(failure)
    ensure
        previous.try(&.close)
    end

    def self.attach(path, kind, source, options = "", restrictions = [] of String)
        flags = restrictions.reduce(0_u32) { |mask, flag| mask | D::Flags[flag] }

        directory(path: path) do |target|
            fd = if kind == "bind" && source == D::DeviceRoot
                LibC.syscall(D::Tree, D::CurrentDirectory, source.to_unsafe, D::CloneTree).to_i
            else
                create(kind: kind, source: source, options: options, attributes: flags)
            end

            if fd.negative?
                raise IO::Error.from_errno(D::Unsafe % path)
            end

            begin
                makePrivate(fd: fd, path: "", flags: D::Empty)

                identity = unique(fd: fd)
                empty = "".to_unsafe

                if LibC.syscall(D::Move, fd, empty, target, empty, D::EmptyBoth).negative?
                    raise IO::Error.from_errno(D::Unsafe % path)
                end

                yield identity
            ensure
                LibC.close(fd)
            end
        end
    rescue failure
        ISM::Error.propagate(failure)
    end
end
