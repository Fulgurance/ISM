module ISM
    class Mirror
        module Default

            LookAhead = 2
            Section = "ADDITIONALSOURCES"
            Entry = /\A    (file|extract|option|passes): (\S+(?: \S+)*)\z/
            FilePattern = /\A[A-Za-z0-9_][A-Za-z0-9_+.~-]{0,220}\z/
            SourceFree = /\A\s*class\s+Target\s*<\s*ISM::(?:Semi)?VirtualSoftware\b/m
            DigestPattern = /\A[0-9a-f]{128}\z/
            Cache = "/var/cache/ism/sources"
            State = "/var/lib/ism-catalogues"
            Limit = 16 << 20
            Lifetime = 90 * 86400
            PublicKey = /\A-----BEGIN PUBLIC KEY-----\r?\n([a-zA-Z0-9+\/=\r\n]+)\r?\n-----END PUBLIC KEY-----\s*\z/
            KeyPrefix = "302a300506032b6570032100"
            Catalogue = "Mirror.bin"
            Signature = "Mirror.sig"
            Magic = "ISM2"
            MaxRecords = 100000
            MaxEntries = 2000000
            MaxDepth = 256
            MaxBytes = 1_i64 << 40
            MaxThreads = 6
            MaxExtractions = 2
            DecoderBudget = 256_i64 << 20
            Xz = ".tar.xz"
            Number = /\A[1-9][0-9]{0,18}\z/
            Size = /\A[1-9][0-9]{0,17}\z/
            Owner = /\A(?:-|@[\w.+-]+:[\w.+-]+=[\w.+~-]+)\z/
            Stamp = /\A[1-9][0-9]{0,18} [a-f0-9]{128}\z/
            Host = /\A[A-Za-z0-9][A-Za-z0-9.-]*(?::[0-9]+)?\z/
            BadSignature = "Invalid mirror authority or Ed25519 signature"
            Mixed = "Mixed or inconsistent mirror catalogues"
            DatesError = "Invalid catalogue dates. Check the clock"
            Rollback = "Mirror rollback or altered generation"
            Expired = "Expired catalogue. Renew signed mirror metadata"
            Warning = "Warning — accepting an expired signed catalogue"
            Unsafe = "Unsafe source cache or authority path %s"
            Missing = "Missing pinned mirror authority. Restore the accepted public key"
            Complete = "Complete"
            Background = "Background"
            Automatic = "Automatic"
            Parallel = 4
            MemoryPerTransfer = 128_i64 << 20
            Unavailable = "Source cache lacks fs-verity. Explicitly permit Reduced fallback for SourceIntegrity to use SHA-512 alone"
            Reduced = "VerifiedFile checks SHA-512 before use without continuous kernel verification"
            SettingsError = "Choose Automatic or Complete for sourcePreparation and Automatic or 1–16 for downloadParallelism"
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
