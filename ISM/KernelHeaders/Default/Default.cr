module ISM
    class KernelHeaders
        module Default
            UsrDirectory = "/usr"
            IncludeDirectory = "#{UsrDirectory}/include"
            SourcesDirectory = "#{UsrDirectory}/src"
            VersionHeader = "#{IncludeDirectory}/linux/version.h"
            TypesHeader = "#{IncludeDirectory}/linux/types.h"
            Makefile = "Makefile"
            TemporaryDirectoryPrefix = "headers-"
        end
    end
end
