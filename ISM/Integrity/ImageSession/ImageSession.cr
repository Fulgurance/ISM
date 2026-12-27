class ISM::Integrity::ImageSession
    property workspace = String.new
    property namespace : File?
    property view : String?
    getter locks = Hash(String, File).new
    getter layers = Hash(String, String).new
    getter cleanup = Array(Tuple(String, Array(String))).new
end
