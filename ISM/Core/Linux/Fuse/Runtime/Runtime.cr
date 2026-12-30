require "../Fuse"

module ISM::Core::Linux::Fuse::Runtime

    alias D = ISM::Core::Linux::Fuse::Default
    alias F = ISM::Core::Linux::Fuse

    {% if file_exists?("/usr/lib64/libfuse3.so.4") && !file_exists?("/usr/lib64/libfuse3.so") %}
        @[Link(ldflags: "-l:libfuse3.so.4")]
    {% else %}
        @[Link("fuse3")]
    {% end %}
    @[Link(ldflags: "-l:libseccomp.so.2")]
    lib Api
        struct Entry
            ino : UInt64
            generation : UInt64
            attr : LibC::Stat
            valid : Float64
            name_valid : Float64
        end

        struct Args
            count : Int32
            values : UInt8**
            allocated : Int32
        end

        fun session = fuse_session_new(args : Args*, ops : Void**, size : LibC::SizeT, data : Void*) : Void*
        fun mount = fuse_session_mount(session : Void*, path : UInt8*) : Int32
        fun run = fuse_session_loop(session : Void*) : Int32
        fun error = fuse_reply_err(request : Void*, code : Int32) : Int32
        fun entry = fuse_reply_entry(request : Void*, item : Entry*) : Int32
        fun attr = fuse_reply_attr(request : Void*, item : LibC::Stat*, ttl : Float64) : Int32
        fun opened = fuse_reply_open(request : Void*, info : Void*) : Int32
        fun link = fuse_reply_readlink(request : Void*, target : UInt8*) : Int32
        fun reply = fuse_reply_buf(request : Void*, bytes : UInt8*, length : LibC::SizeT) : Int32
        fun add = fuse_add_direntry(request : Void*, buf : UInt8*, size : LibC::SizeT, name : UInt8*, item : LibC::Stat*, offset : Int64) : LibC::SizeT
        struct Comparison
            argument : UInt32
            operation : Int32
            first : UInt64
            second : UInt64
        end

        fun init = seccomp_init(action : UInt32) : Void*
        fun number = seccomp_syscall_resolve_name(name : UInt8*) : Int32
        fun rule = seccomp_rule_add_array(ctx : Void*, action : UInt32, number : Int32, count : UInt32, data : Void*) : Int32
        fun attribute = seccomp_attr_set(ctx : Void*, attribute : Int32, value : UInt32) : Int32
        fun load = seccomp_load(ctx : Void*) : Int32
        fun prctl(option : Int32, ...) : Int32
        fun groups = setgroups(count : LibC::SizeT, ids : UInt32*) : Int32
        fun uid = setresuid(a : UInt32, b : UInt32, c : UInt32) : Int32
        fun gid = setresgid(a : UInt32, b : UInt32, c : UInt32) : Int32
        fun unshare(flags : Int32) : Int32
        fun limit = setrlimit(resource : Int32, values : UInt64*) : Int32
        fun quit = _exit(code : Int32) : NoReturn
    end

    @@nodes = Hash(UInt64, F::Node).new
    @@children = Hash(UInt64, Hash(String, UInt64)).new
    @@links = Hash(UInt64, UInt64).new(0_u64)
    @@length = 0_i64
    @@salt = Bytes.empty
    @@leaves = Bytes.empty

    def self.state(id)
        node = @@nodes[id]
        item = LibC::Stat.new
        item.st_ino = id
        item.st_mode = node[:mode].to_u32
        item.st_uid = node[:uid]
        item.st_gid = node[:gid]
        item.st_size = node[:size]
        item.st_nlink = @@links[id]
        item.st_blksize = D::Block
        item.st_blocks = (item.st_size + 511) // 512
        item
    rescue failure
        Api.quit(1)
    end

    def self.lookup(request : Void*, parent : UInt64, name : UInt8*) : Nil
        if id = @@children[parent][String.new(name)]?
            item = Api::Entry.new
            item.ino = id
            item.attr = state(id: id)

            Api.entry(request, pointerof(item))
        else
            Api.error(request, Errno::ENOENT.value)
        end
    rescue failure
        Api.quit(1)
    end

    def self.attr(request : Void*, id : UInt64, info : Void*) : Nil
        item = state(id: id)

        Api.attr(request, pointerof(item), 0.0)
    rescue failure
        Api.quit(1)
    end

    def self.link(request : Void*, id : UInt64) : Nil
        Api.link(request, @@nodes[id][:link])
    rescue failure
        Api.quit(1)
    end

    def self.opened(request : Void*, id : UInt64, info : Void*) : Nil
        if (info.as(Int32*).value & 3).zero?
            # fuse_file_info.keep_cache, Linux libfuse 3 ABI
            info.as(UInt32*)[1] |= 4_u32
            Api.opened(request, info)
        else
            Api.error(request, Errno::EROFS.value)
        end
    rescue failure
        Api.quit(1)
    end

    def self.directory(request : Void*, id : UInt64, size : UInt64, offset : Int64, info : Void*) : Nil
        output = Bytes.new(size.to_i)
        used = 0

        @@children[id].each_with_index do |(name, child), index|
            if index >= offset
                item = state(id: child)
                remaining = output.size - used
                count = Api.add(request, output.to_unsafe + used, remaining, name, pointerof(item), index.to_i64 + 1)

                if count > remaining
                    break
                end

                used += count.to_i
            end
        end

        Api.reply(request, output, used)
    rescue failure
        Api.quit(1)
    end

    def self.read(request : Void*, id : UInt64, size : UInt64, offset : Int64, info : Void*) : Nil
        node = @@nodes[id]
        position = node[:offset] + offset
        length = Math.min(size.to_i64, Math.max(0_i64, node[:size] - offset)).to_i
        output = Bytes.new(length)
        done = 0

        while done < length
            index, skip = position.divmod(D::Block)
            start = index * D::Block
            block = Bytes.new(Math.min(D::Block.to_i64, @@length - start).to_i)

            unless LibC.pread(2, block.to_unsafe.as(Void*), block.size, start) == block.size &&
                   F.hash(salt: @@salt, bytes: block) == @@leaves[index.to_i * 64, 64]
                Api.quit(1)
            end

            count = Math.min(length - done, block.size - skip.to_i)

            output[done, count].copy_from(block[skip.to_i, count])
            done += count
            position += count
        end

        Api.reply(request, output, length)
    rescue failure
        Api.quit(1)
    end

    def self.restrict
        uid = ARGV[0].to_u32
        gid = ARGV[1].to_u32
        none = StaticArray[0_u64, 0_u64]
        memory = StaticArray[2147483648_u64, 2147483648_u64]

        unless uid > 0 && gid > 0 && Api.unshare(0x40000000) == 0 &&
               Api.limit(4, none) == 0 && Api.limit(9, memory) == 0 &&
               LibC.chroot(".") == 0 && LibC.chdir("/") == 0 && Api.groups(0, nil) == 0 &&
               Api.gid(gid, gid, gid) == 0 && Api.uid(uid, uid, uid) == 0 &&
               Api.prctl(4, 0, 0, 0, 0) == 0 && Api.prctl(38, 1, 0, 0, 0) == 0 &&
               Api.prctl(1, 9, 0, 0, 0) == 0 && LibC.getppid == ARGV[2].to_i
            Api.quit(1)
        end
    rescue failure
        Api.quit(1)
    end

    def self.start
        IO::FileDescriptor.set_blocking(1, true)
        IO::FileDescriptor.set_blocking(0, true)

        restrict

        name = "ism-fuse-worker"
        argv = [name.to_unsafe, Pointer(UInt8).null]
        args = Api::Args.new
        args.count = 1
        args.values = argv.to_unsafe
        ops = StaticArray(Void*, 28).new(Pointer(Void).null)
        ops[2] = (->lookup(Void*, UInt64, UInt8*)).pointer
        ops[4] = (->attr(Void*, UInt64, Void*)).pointer
        ops[6] = (->link(Void*, UInt64)).pointer
        ops[14] = (->opened(Void*, UInt64, Void*)).pointer
        ops[15] = (->read(Void*, UInt64, UInt64, Int64, Void*)).pointer
        ops[20] = ops[14]
        ops[21] = (->directory(Void*, UInt64, UInt64, Int64, Void*)).pointer
        session = Api.session(pointerof(args), ops, sizeof(typeof(ops)), nil)

        if session.null? || Api.mount(session, "/dev/fd/1") != 0
            Api.quit(1)
        end

        context = Api.init(0x00050001_u32)

        D::Calls.each do |call|
            if context.null? || Api.rule(context, 0x7fff0000_u32, Api.number(call), 0, nil) != 0
                Api.quit(1)
            end
        end

        # Allow the garbage collector to signal threads only within this worker.
        target = Api::Comparison.new
        target.operation = 4
        target.first = Process.pid.to_u64

        if Api.rule(context, 0x7fff0000_u32, Api.number("tgkill"), 1_u32, pointerof(target).as(Void*)) != 0
            Api.quit(1)
        end

        if Api.attribute(context, 4, 1_u32) != 0 || Api.load(context) != 0
            Api.quit(1)
        end

        length = STDIN.read_bytes(UInt32, IO::ByteFormat::LittleEndian)

        if length > D::Limit
            Api.quit(1)
        end

        inventory = F::Inventory.from_json(STDIN.read_string(length.to_i))
        @@length = inventory[:length]
        @@salt = inventory[:salt].hexbytes
        @@leaves = Bytes.new(((@@length + D::Block - 1) // D::Block * 64).to_i)

        STDIN.read_fully(@@leaves)

        unless F.root(salt: @@salt, leaves: @@leaves) == inventory[:root]
            Api.quit(1)
        end

        ids = Hash(String, UInt64).new

        inventory[:nodes].each_with_index do |node, index|
            path = node[:path]
            group = node[:group]
            id = group.empty? ? index.to_u64 + 1 : ids[group]

            ids[path] = id
            @@links[id] += 1
            @@nodes[id] ||= node

            if node[:mode] & D::Mask == D::DirectoryMode
                @@children[id] = Hash(String, UInt64).new
            end

            unless path == D::Root
                @@children[ids[File.dirname(path)]][File.basename(path)] = id
            end
        end

        ready = D::Ready

        unless LibC.write(0, pointerof(ready).as(Void*), 1) == 1 && Api.run(session) == 0
            Api.quit(1)
        end

        Api.quit(0)
    rescue failure
        Api.quit(1)
    end
end

ISM::Core::Linux::Fuse::Runtime.start
