module ISM
    module Core
        class LibraryProviders
            module Default

                alias Identity = LibraryDependencies::Default::LibraryIdentity
                LibraryName = /\A(?:lib|ld-)[^\/\s]*\.so(?:\.[^\/\s]+)*\z/
                AmbiguousProvider = "Several staged files provide %s. Supply an explicit runtime link."
                InvalidLink = "The staged runtime link %s does not select the expected library %s."
                IncorrectProvider = "Expected %s to select %s, but it selects %s."
                WrongIdentity = "The installed ELF identity no longer matches %s at %s."
                NoProvider = "no compatible provider"
                MissingCache = "The loader cache does not contain the requested provider %s at %s."
                LoaderPaths = ["/usr/sbin/ldconfig", "/sbin/ldconfig", "/usr/bin/ldconfig", "/bin/ldconfig"]
                CacheFailure = "%s exited with status %s. %s"
                RefreshArguments = " -X"
                InspectArguments = " -p"
                MissingLoader = "Cannot refresh the target shared library cache because ldconfig is missing."
                InvalidCache = "Could not verify the contents of the target shared library cache."
                CacheHeader = /^\s*\d+ libs? found in cache/
                GlibcRuntime = "libc.so.6"
                CacheLocation = "/etc/ld.so.cache"

            end
        end
    end
end
