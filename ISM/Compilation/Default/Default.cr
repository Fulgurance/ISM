module ISM::Compilation::Default

    Compiler = "/usr/bin/crystal"
    Inspect = "/usr/bin/readelf"
    Output = "ism"
    Cache = ".ism-worker-cache"
    Key = ".ism-worker-key"
    Flags = ["--release", "--link-flags=-Wl,-z,relro,-z,now,-z,noexecstack -pie"]
    Sources = ["Downloader/Downloader", "FileWorker/Runtime/Runtime", "Worker/Inventory/Inventory", "Elf/Runtime/Runtime", "Linux/Fuse/Runtime/Runtime", "InstallationRuntime/InstallationRuntime"]
    Inputs = ["ISM/Core/Downloader/**/*.cr", "ISM/Core/FileWorker/Runtime/**/*.cr", "ISM/Core/Worker/Inventory/**/*.cr", "ISM/Core/Elf/**/*.cr", "ISM/Core/Linux/Fuse/**/*.cr", "ISM/**/*.cr"]
    Options = [[] of String, ["--prelude=empty"], ["-Dpreview_mt", "-Dexecution_context"], [] of String, [] of String, [] of String]
    Unsafe = "Invalid local worker cache or key. Check its ownership and contents before a clean build"
    Invalid = "Expected PIE, full RELRO and a non-executable stack"
end
