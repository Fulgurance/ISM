class ISM::CommandLine::CatalogueData

    module Default

        Directory = "catalogues"
        Filename = ".bin"
        Domain = "ISM-Software-Catalogue"
        Hex = /\A[0-9a-f]+\z/
        Header = "ISM-Catalogue-2"
        Limit = 512 * 1024 * 1024
        MaxRecord = 16 * 1024 * 1024
        Invalid = "Software catalogue authentication or format check failed"
        Changed = "The software catalogue changed. Resolve the installation plan again."
        Memory = "ism-catalogue"
        Sealed = "SealedMemory"
        Private = "PrivateMemory"
        Event = "SoftwareCatalogue"
        Missing = "-"
    end
end
