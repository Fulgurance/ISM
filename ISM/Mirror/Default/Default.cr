module ISM
    class Mirror
        module Default

            Section = "ADDITIONALSOURCES"
            Entry = /\A    (file|extract|option|passes): (\S+(?: \S+)*)\z/
            FilePattern = /\A[A-Za-z0-9_][A-Za-z0-9_+.~-]{0,220}\z/
            SourceFree = /\A\s*class\s+Target\s*<\s*ISM::(?:Semi)?VirtualSoftware\b/m
            DigestPattern = /\A[0-9a-f]{128}\z/
            Cache = "/var/cache/ism/sources"
            Python = "/usr/bin/python3"
            Interpreter = ["-I", "-S", "-c", {{ read_file("#{__DIR__}/../catalogue.py") }}]
            Invalid = "Invalid additional source declaration or catalogue entry for %s"
            Failed = "Unable to prepare verified sources"
            Preparing = "Preparing verified sources"
            Main = "sources"
            Extra = "additions"
            Standalone = "-"
            Unpacked = ".ism-addition-"
            CodeName = "Uk"
            Urls = ["ism-mirror.co.uk"]
            MainUrl = 0
            SourcesLinkDirectory = "/sources/"

        end
    end
end
