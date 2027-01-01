require "../Default/Default"
require "../Hardening"

module ISM::Core::Hardening::Runtime

    @[Link(ldflags: "-l:libseccomp.so.2")]
    lib Native

        fun seccomp_init(action : UInt32) : Void*
        fun seccomp_rule_add(ctx : Void*, action : UInt32, syscall : Int32, count : UInt32, ...) : Int32
        fun seccomp_load(ctx : Void*) : Int32
        fun seccomp_syscall_resolve_name(name : UInt8*) : Int32
        fun alarm(seconds : UInt32) : UInt32
        fun setrlimit(resource : Int32, values : UInt64*) : Int32
    end

    def self.run
        memory = StaticArray[Default::Memory, Default::Memory]
        cpu = StaticArray[Default::Seconds.to_u64, Default::Seconds.to_u64]
        context = Native.seccomp_init(0x50001_u32)

        if context.null? || Native.setrlimit(9, memory) != 0 || Native.setrlimit(0, cpu) != 0
            return false
        end

        Native.alarm(Default::Seconds)

        Default::Calls.each do |name|
            number = Native.seccomp_syscall_resolve_name(name)

            if number < 0 || Native.seccomp_rule_add(context, 0x7fff0000_u32, number, 0) != 0
                return false
            end
        end

        if Native.seccomp_load(context) != 0
            return false
        end

        Hardening.validate(input: STDIN)
        true
    rescue failure
        false
    end
end

exit(ISM::Core::Hardening::Runtime.run ? 0 : 1)
