class ISM::Integrity::Manifest
    include ISM::Core::Data::Exportable

    property format = String.new
    property package = String.new
    property generation = String.new
    property stage = String.new
    property installationPass = String.new
    property information = String.new
    property signer = String.new
    property previous = String.new
    property securityMap = String.new
    property protections = String.new
    property compilationGrants = String.new
    property binarySecurity = Array(String).new
    property files = Array(ISM::Software::Information::InstalledFile).new
end
