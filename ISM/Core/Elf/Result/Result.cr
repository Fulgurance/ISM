require "json"

module ISM::Core::Elf

    alias SecurityInfo = NamedTuple(pie: Bool?, relro: String, immediate: Bool?, executableStack: Bool?, writableExecutable: Bool, interpreter: String?, buildId: String?)
    alias Result = NamedTuple(method: String, architecture: Tuple(UInt8, UInt8, UInt16), loadable: Bool, needed: Array(String), soname: String?, rpath: String?, runpath: String?, requirements: Hash(String, Array(String)), definitions: Array(String), security: SecurityInfo)
    alias Mapping = NamedTuple(name: String, path: String, flags: UInt32, capability: UInt64, platform: String?)
end
