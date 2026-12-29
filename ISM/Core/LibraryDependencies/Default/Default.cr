module ISM
    module Core
        class LibraryDependencies
            module Default

                InvalidProvider = "%s requires %s, but %s is not a loadable shared library."
                LibraryFamily = /\A(.+\.so)\.\d+(?:\.\d+)*\z/
                MissingLibrary = "%s requires %s, but no compatible library was found."
                WrongName = "%s requires %s, but %s declares %s."
                MissingVersion = "%s requires %s from %s, but %s does not provide it."
                OldLibrary = "%s still uses the retired library %s. Rebuild the dependent software."
                MixedLibraries = "%s may load both %s and %s. Check their compatibility."
                IncompleteRuntime = "Could not complete the shared library check. %s"
                InvalidRecord = "An installed software record could not be read."
                MissingObject = "Could not inspect %s."
                RuntimeContext = "%s (%s)"
                DynamicObjectType = 3
                ExecutableObjectType = 2
                ElfMagic = Bytes[0x7f, 0x45, 0x4c, 0x46]
                BatchSize = 96
                DynamicEntry = /\((NEEDED|SONAME|RPATH|RUNPATH)\).*?\[([^\]]+)\]/
                DynamicSectionHeader = "Dynamic section at offset "
                NoDynamicSection = "There is no dynamic section in this file."
                IncompleteInspection = "Incomplete ELF inspection for %s"
                alias LibraryIdentity = Tuple(String, UInt8, UInt8, UInt16)
                LoaderCachePath = "etc/ld.so.cache"
                LoaderCacheEntry = /^\s*(\S+)\s+\([^)]*\)\s+=>\s+(\/\S+)\s*$/
                DefaultDirectories = ["/lib", "/usr/lib", "/lib64", "/usr/lib64"]
                MuslSearchPathPattern = "etc/ld-musl-*.path"
                SearchPathSeparator = /[:\n]/
                OriginToken = /\$\{ORIGIN\}|\$ORIGIN\b/
                EnvironmentVariable = "LC_ALL"
                InspectionLocale = "C"
                LibraryPathLimit = 40

            end
        end
    end
end
