class ISM::Integrity::DependencySession

    record Layer, name : String, number : Int32?, manifest : String, attachment : String

    property implementation = Core::Security::Policy::Default::Verity
    property format = Core::Security::Policy::Default::Erofs
    property copyEntries = Array(Entry).new
    property immutableCopy = false
    getter sealedNodes = Set(Tuple(UInt64, UInt64)).new
    property container : IO::FileDescriptor?
    property stoppingFuse = false
    property fuseProcess : Process?
    property fuseExit : Channel(Bool)?
    property cancel : Proc(Nil)?
    property fuseBody = String.new
    property leaves = Bytes.empty
    property serial = 0
    property attachment = Core::Security::Policy::Default::Loop
    property preverify = true
    property workspace = String.new
    property namespace : File?
    property view : String?
    getter locks = Hash(String, File).new
    getter layers = Hash(String, Layer).new
    getter cleanup = Array(Tuple(String, Array(String))).new
end
