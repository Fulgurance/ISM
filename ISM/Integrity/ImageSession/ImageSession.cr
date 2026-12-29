class ISM::Integrity::ImageSession

    record Layer, name : String, number : Int32, manifest : String

    property implementation = Core::Security::Policy::Default::Verity
    property preverify = true
    property workspace = String.new
    property namespace : File?
    property view : String?
    getter locks = Hash(String, File).new
    getter layers = Hash(String, Layer).new
    getter cleanup = Array(Tuple(String, Array(String))).new
end
