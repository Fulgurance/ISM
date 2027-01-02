class ISM::Core::Memory::Secret

    alias D = Default
    alias Policy = ISM::Core::Security::Policy::Default

    lib Native

        fun pageSize = getpagesize : Int32
        fun lock = mlock(address : Void*, size : UInt64) : Int32
        fun wipe = explicit_bzero(address : Void*, size : UInt64)
    end

    @pointer = Pointer(UInt8).null
    @base = Pointer(UInt8).null
    @library = Pointer(Void).null
    @span = 0_u64
    @access = Atomic(Int32).new(0)
    @tag = StaticArray(UInt8, D::Canary).new(0)
    @ready = false
    getter locked = true
    getter size : Int32

    def initialize(@size : Int32)
        allocateArea
    end

    private def symbol(name)
        value = LibC.dlsym(@library, name)

        if value.null?
            raise IO::Error.new(D::Missing)
        end

        value
    rescue failure
        ISM::Error.propagate(failure)
    end

    private def allocateArea
        unless @size.in?(1..D::Limit)
            raise ArgumentError.new(D::Failure)
        end

        rules = ISM::Core::Security::Resolution.parse(data: Ism.hostSettings.fallbackRules)
        choice = rules.preference(name: Policy::Confidential)
        page = Native.pageSize.to_u64
        @span = ((@size.to_u64 + D::Canary + page - 1) // page) * page

        if choice != Policy::Protected
            @library = LibC.dlopen(D::Library, LibC::RTLD_NOW)

            if @library.null? && (rules.fallback(name: Policy::Confidential) == Policy::Off || !rules.alternatives.fetch(Policy::Confidential, [] of String).includes?(Policy::Protected))
                raise IO::Error.new(D::Missing)
            end
        end

        if @library.null?
            mapping = LibC.mmap(nil, @span + 2 * page, D::Inaccessible, D::AnonymousPrivate, -1, 0).as(UInt8*)

            if mapping.address == UInt64::MAX
                raise IO::Error.new(D::Failure)
            end

            @base = mapping + page
            @pointer = @base + @span - @size

            unless LibC.mprotect(@base, @span, D::Writable) == 0
                raise IO::Error.new(D::Failure)
            end

            Random::Secure.random_bytes(@tag.to_slice)
            (@pointer - D::Canary).copy_from(@tag.to_unsafe, D::Canary)
        else
            init = Proc(Int32).new(symbol(name: "sodium_init"), Pointer(Void).null)
            allocate = Proc(UInt64, UInt8*).new(symbol(name: "sodium_malloc"), Pointer(Void).null)

            symbol(name: "sodium_free")

            if init.call < 0
                raise IO::Error.new(D::Failure)
            end

            @pointer = allocate.call(@size.to_u64)

            if @pointer.null?
                raise IO::Error.new(D::Failure)
            end

            @base = Pointer(UInt8).new((@pointer.address - D::Canary) // page * page)
        end

        unless LibC.madvise(@base, @span, D::NoDump) == 0 && LibC.madvise(@base, @span, D::NoFork) == 0
            raise IO::Error.new(D::Failure)
        end

        if Native.lock(@base, @span) != 0
            unless Errno.value.in?(Errno::ENOMEM, Errno::EPERM, Errno::EAGAIN) && rules.overrides[Policy::Confidential]? == Policy::ReducedMode
                raise IO::Error.new(D::Locked)
            end

            @locked = false

            STDERR.puts(D::Warning)
        end

        method = @library.null? ? Policy::Protected : Policy::Sodium
        @ready = true

        ISM::Log.event(kind: Policy::Confidential, status: @locked ? Policy::Required : Policy::ReducedMode, detail: method)

        Native.wipe(@pointer, @size.to_u64)
        protect(mode: D::Inaccessible)
    rescue failure
        close
        ISM::Error.propagate(failure)
    end

    private def protect(mode)
        unless LibC.mprotect(@base, @span, mode) == 0
            raise IO::Error.new(D::Failure)
        end
    rescue failure
        ISM::Error.propagate(failure)
    end

    def access(write = false, &)
        unless @access.compare_and_set(0, 1)[1]
            raise IO::Error.new(D::Busy)
        end

        begin
            protect(mode: write ? D::Writable : D::ReadOnly)
            yield @pointer.to_slice(@size)
        ensure
            begin
                protect(mode: D::Inaccessible)
                @access.set(0)
            rescue failure
                @access.set(2)
                release
                ISM::Error.propagate(failure)
            end
        end
    rescue failure
        ISM::Error.propagate(failure)
    end

    def close
        old, claimed = @access.compare_and_set(0, 2)

        if claimed
            release
        elsif old != 2
            raise IO::Error.new(D::Busy)
        end
    rescue failure
        ISM::Error.propagate(failure)
    end

    private def release
        if !@pointer.null?
            if @library.null?
                begin
                    if @ready
                        protect(mode: D::Writable)

                        damaged = LibC.memcmp(@pointer - D::Canary, @tag.to_unsafe, D::Canary) != 0

                        Native.wipe(@base, @span)

                        if damaged
                            raise IO::Error.new(D::Failure)
                        end
                    end
                ensure
                    page = Native.pageSize.to_u64

                    unless LibC.munmap(@base - page, @span + 2 * page) == 0
                        raise IO::Error.new(D::Failure)
                    end
                end
            else
                free = Proc(UInt8*, Nil).new(symbol(name: "sodium_free"), Pointer(Void).null)

                free.call(@pointer)
            end
        end
    rescue failure
        ISM::Error.propagate(failure)
    ensure
        if !@library.null?
            LibC.dlclose(@library)
        end
    end

    def self.load(path, size)
        secret = new(size: size)

        secret.access(write: true) do |bytes|
            File.open(filename: path) do |file|
                file.read_buffering = false
                file.read_fully(bytes)
            end
        end

        secret
    rescue failure
        secret.try(&.close)
        ISM::Error.propagate(failure)
    end

    def self.generate(size)
        secret = new(size: size)

        secret.access(write: true) { |bytes| Random::Secure.random_bytes(bytes) }
        secret
    rescue failure
        secret.try(&.close)
        ISM::Error.propagate(failure)
    end

    def shorten(length)
        unless @access.compare_and_set(0, 1)[1]
            raise IO::Error.new(D::Busy)
        end

        begin
            unless length.in?(1..size)
                raise ArgumentError.new(D::Failure)
            end

            @size = length
        ensure
            @access.set(0)
        end
    rescue failure
        ISM::Error.propagate(failure)
    end

    def matches(other)
        unless other && other.size == size
            return false
        end

        access do |left|
            other.access do |right|
                difference = 0_u8

                size.times { |index| difference |= left[index] ^ right[index] }
                difference.zero?
            end
        end
    rescue failure
        ISM::Error.propagate(failure)
    end

    def inspect(io : IO) : Nil
        io << D::Hidden
    rescue failure
        ISM::Error.propagate(failure)
    end

    def to_s(io : IO) : Nil
        io << D::Hidden
    rescue failure
        ISM::Error.propagate(failure)
    end
end
