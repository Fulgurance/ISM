require "../Default/Default"
require "../Result/Result"
require "./Reader"
require "c/dlfcn"

module ISM::Core::Elf::Runtime

    alias D = ISM::Core::Elf::Default

    @[Link(ldflags: "-l:libseccomp.so.2")]
    lib Api
        fun mount(source : UInt8*, target : UInt8*, system : UInt8*, flags : UInt64, options : Void*) : Int32
        fun alarm(seconds : UInt32) : UInt32
        fun execveat(fd : Int32, path : UInt8*, argv : UInt8**, env : UInt8**, flags : Int32) : Int32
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

    class Library
        def initialize(native)
            @lib = native ? LibC.dlopen(D::Library, LibC::RTLD_NOW) : Pointer(Void).null

            if native && @lib.null?
                Api.quit(78)
            end
        end

        private def symbol(name)
            pointer = LibC.dlsym(@lib, name)

            if pointer.null?
                Api.quit(1)
            end

            pointer
        rescue failure
            Api.quit(1)
        end

        def openObject(bytes, count)
            version = Proc(UInt32, UInt32).new(symbol(name: "elf_version"), Pointer(Void).null)
            memory = Proc(UInt8*, UInt64, Void*).new(symbol(name: "elf_memory"), Pointer(Void).null)
            headers = Proc(Void*, UInt64*, Int32).new(symbol(name: "elf_getphdrnum"), Pointer(Void).null)

            if version.call(1_u32) != 1
                Api.quit(1)
            end

            handle = memory.call(bytes.to_unsafe, bytes.size.to_u64)
            total = 0_u64

            if handle.null? || headers.call(handle, pointerof(total)) != 0 || total != count
                Api.quit(1)
            end

            handle
        rescue failure
            Api.quit(1)
        end

        def segment(handle, index)
            phdr = Proc(Void*, Int32, UInt64*, UInt64*).new(symbol(name: "gelf_getphdr"), Pointer(Void).null)
            words = StaticArray(UInt64, 7).new(0_u64)

            if phdr.call(handle, index, words.to_unsafe).null?
                Api.quit(1)
            end

            {words[0] & 0xffffffff_u64, words[0] >> 32, words[1], words[2], words[4]}
        rescue failure
            Api.quit(1)
        end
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

    private def self.tool(method)
        executable = method == D::External ? "/readelf" : "/ldconfig"
        path = File.join(D::Tools, "snapshot")
        fd = LibC.open(File.join(D::Tools, executable), LibC::O_RDONLY | LibC::O_CLOEXEC | LibC::O_NOFOLLOW)
        limits = StaticArray[64_u64, 64_u64]

        unless fd >= 0
            Api.quit(1)
        end

        unless LibC.fcntl(fd, 1030, 900) == 900
            Api.quit(1)
        end

        unless Api.limit(7, limits) == 0
            Api.quit(1)
        end

        unless Api.unshare(0x20000) == 0
            Api.quit(1)
        end

        unless Api.mount(nil, "/", nil, 0x44000_u64, nil) == 0
            Api.quit(1)
        end

        unless Api.mount("tmpfs", path, "tmpfs", 14_u64, "mode=755,size=1G".to_unsafe.as(Void*)) == 0
            Api.quit(1)
        end

        snapshot = File.join(path, "input")

        File.open(filename: snapshot, mode: "w", perm: 0o444) do |output|
            IO.copy(STDIN, output)
        end
        File.chmod(path: snapshot, permissions: 0o444)

        unless Api.mount(nil, path, nil, 47_u64, nil) == 0
            Api.quit(1)
        end

        LibC.close(fd)
    rescue failure
        Api.quit(1)
    end

    def self.start
        Api.alarm(30_u32)

        method = ARGV[3]
        external = method.in?(D::External, D::Loader)
        library = Library.new(native: method == D::Native)

        IO::FileDescriptor.set_blocking(1, true)
        IO::FileDescriptor.set_blocking(0, true)

        if external
            tool(method: method)
        end

        restrict

        calls = external ? D::Calls + D::ToolCalls : D::Calls

        context = Api.init(0x00050001_u32)

        calls.each do |call|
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

        if external
            target.first = 900_u64

            if Api.rule(context, 0x7fff0000_u32, Api.number("execveat"), 1_u32, pointerof(target).as(Void*)) != 0
                Api.quit(1)
            end
        end

        if Api.attribute(context, 4, 1_u32) != 0 || Api.load(context) != 0
            Api.quit(1)
        end

        if external
            args = method == D::External ? ["/readelf", "-Wd", "--", D::Input] : ["/ldconfig", "-p", "-C", D::Input]
            pointers = args.map(&.to_unsafe) << Pointer(UInt8).null
            env = ["LC_ALL=C".to_unsafe, Pointer(UInt8).null]

            Api.execveat(900, "", pointers.to_unsafe, env.to_unsafe, 4096)
            Api.quit(1)
        end

        size = STDIN.as(IO::FileDescriptor).info.size.to_i

        unless size.in?(1..D::Maximum)
            Api.quit(1)
        end

        bytes = Bytes.new(size)

        STDIN.read_fully(bytes)

        reader = Reader.new(bytes: bytes)
        body = method == D::Cache ? reader.cache.to_json : reader.inspectBinary(method: method, library: library).to_json

        if body.bytesize > D::Limit
            Api.quit(1)
        end

        STDOUT.print(body)
        STDOUT.flush
        Api.quit(0)
    rescue failure
        Api.quit(1)
    end
end

ISM::Core::Elf::Runtime.start
