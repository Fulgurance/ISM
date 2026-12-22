module ISM
    module Core
        # Manage public libraries through the same staged files and ownership records as the installer.
        # Example: a downgrade selects libdemo.so.1.2 even while libdemo.so.1.8 still exists.
        class LibraryProviders

            @directories : Set(String) = LibraryDependencies::Default::DefaultDirectories.to_set
            @selected = Hash(Default::Identity, String).new

            # Release the temporary selection after the installation record takes ownership.
            # Example: the next installer may replace another version of the same library.
            def clearSelection
                @links.clear
                @selected.clear
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            def selected? : Bool
                return !@selected.empty?
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            getter links = Set(String).new

            # Include directories already known to the loader without publishing private application links.
            # Example: a configured /opt/lib directory can contain a system-wide provider.
            def readDirectories(cache : String)
                cache.each_line do |line|
                    entry = LibraryDependencies::Default::LoaderCacheEntry.match(line)

                    if entry
                        @directories << File.dirname(entry[2])
                    end
                end
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            # Identify providers by SONAME, ELF class, byte order and machine.
            # Example: installing a 32-bit library does not select it for a 64-bit consumer.
            def stage(root : String, stagedRoot : String, files : Array(String), previous, retained, requester : String)
                clearSelection
                candidates = files.select do |path|
                    recorded = path.lchop(stagedRoot)
                    @directories.includes?(File.dirname(recorded)) && Default::LibraryName.matches?(File.basename(path))
                end

                groups = LibraryDependencies.libraryIdentities(paths: candidates).group_by do |path, identity|
                    identity
                end

                if groups.empty?
                    return
                end

                owners = retainedOwners(retained: retained)

                groups.each do |identity, providers|
                    if !Default::LibraryName.matches?(identity.first)
                        next
                    end

                    paths = providers.map { |pair| pair.first }

                    path = selectProvider(stagedRoot: stagedRoot, name: identity.first, paths: paths)
                    recorded = path.lchop(stagedRoot)
                    link = File.join(File.dirname(recorded), identity.first)
                    checkOwnership(root: root, link: link, recorded: recorded, previous: previous, owners: owners, requester: requester)
                    stageLink(stagedRoot: stagedRoot, link: link, recorded: recorded, files: files)
                    @selected[identity] = recorded
                end
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            # Prefer a link supplied by the installer. Never guess from filename ordering.
            # Example: libfoo.so.1 can point to one of two files with the same SONAME.
            private def selectProvider(stagedRoot : String, name : String, paths : Array(String)) : String
                directories = paths.map { |path| File.dirname(path) }.uniq

                if directories.size != 1
                    raise IO::Error.new(Default::AmbiguousProvider % name.inspect)
                end

                link = File.join(directories.first, name)

                if File.info?(link, follow_symlinks: false)
                    target = LibraryDependencies.resolveTargetFile(root: stagedRoot, path: link.lchop(stagedRoot))

                    if target && paths.includes?(target)
                        return target
                    end

                    raise IO::Error.new(Default::InvalidLink % {link.lchop(stagedRoot).inspect, name.inspect})
                end

                if paths.size != 1
                    raise IO::Error.new(Default::AmbiguousProvider % name.inspect)
                end

                return paths.first
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            # Index retained claims once per installation.
            # Example: a second release may own the public link even if it has a different filename.
            private def retainedOwners(retained)
                owners = Hash(String, String).new

                retained.each do |software|
                    label = software.fullVersionName

                    software.installedFiles.each do |file|
                        if Default::LibraryName.matches?(File.basename(file.path))
                            owners[file.path] = label
                        end
                    end
                end

                return owners
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            # Require an existing runtime link to belong to the selected release.
            # Example: installing an additional version cannot take the existing version's runtime link.
            private def checkOwnership(root : String, link : String, recorded : String, previous, owners, requester : String)
                active = LibraryDependencies.resolveTargetFile(root: root, path: link)
                paths = [link, recorded]

                if active
                    paths << active.lchop(root.rstrip('/'))
                end

                paths.each do |path|
                    owner = owners[path]?

                    if owner
                        raise IO::Error.new(Interface.conflict(path, owner, requester))
                    end
                end

                provider = File.join(root, recorded.lchop('/'))

                if link != recorded && File.info?(provider, follow_symlinks: false) && !previous.has_key?(recorded)
                    raise IO::Error.new(Interface.conflict(recorded, Interface::Default::Unmanaged, requester))
                end

                destination = File.join(root, link.lchop('/'))

                if !File.info?(destination, follow_symlinks: false) || previous.has_key?(link)
                    return
                end

                raise IO::Error.new(Interface.conflict(link, Interface::Default::Unmanaged, requester))
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            # Add missing runtime links to staging so normal collision checks and checksums cover them.
            # Example: publish libdemo.so.1.2 before its relative link libdemo.so.1.
            private def stageLink(stagedRoot : String, link : String, recorded : String, files : Array(String))
                if link == recorded
                    return
                end

                staged = File.join(stagedRoot, link.lchop('/'))

                if !File.symlink?(staged)
                    File.symlink(File.basename(recorded), staged)
                    files << staged
                end

                @links << link
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            # Select the target's loader utility, including systems with a merged /usr.
            # Example: a musl target without ldconfig still receives link and identity checks.
            def loader(root : String, required : Bool = true) : String?
                Default::LoaderPaths.each do |path|
                    resolved = LibraryDependencies.resolveTargetFile(root: root, path: path)

                    if resolved && File::Info.executable?(resolved)
                        return path
                    end
                end

                if !required
                    return nil
                end

                glibc = LibraryDependencies::Default::DefaultDirectories.any? do |directory|
                    LibraryDependencies.resolveTargetFile(root: root, path: File.join(directory, Default::GlibcRuntime))
                end

                if glibc || LibraryDependencies.resolveTargetFile(root: root, path: Default::CacheLocation)
                    raise IO::Error.new(Default::MissingLoader)
                end

                return nil
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            # Reopen the target files on each side of ldconfig. Cached paths may have changed.
            # Example: detect a provider replaced by a different architecture before recording success.
            def verify(root : String, cache : String? = nil)
                paths = Hash(String, Default::Identity).new

                @selected.each do |identity, recorded|
                    expected = LibraryDependencies.resolveTargetFile(root: root, path: recorded, followFinalLink: false)
                    link = File.join(File.dirname(recorded), identity.first)
                    actual = LibraryDependencies.resolveTargetFile(root: root, path: link)

                    if !expected || actual != expected
                        raise IO::Error.new(Default::IncorrectProvider % {link.inspect, recorded.inspect, actual || Default::NoProvider})
                    end

                    paths[expected] = identity
                end

                found = LibraryDependencies.libraryIdentities(paths: paths.keys)

                paths.each do |path, identity|
                    if found[path]? != identity
                        raise IO::Error.new(Default::WrongIdentity % {identity.first.inspect, path.inspect})
                    end
                end

                if cache
                    verifyCache(root: root, cache: cache, paths: paths)
                end
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            # Verify the first compatible cache entry for each selected SONAME.
            # Example: a stale earlier entry in /lib must not hide the selected /usr/lib provider.
            private def verifyCache(root : String, cache : String, paths)
                pending = paths.invert
                names = pending.keys.map { |identity| identity.first }.to_set
                header = false

                cache.each_line do |line|
                    if Default::CacheHeader.matches?(line)
                        header = true
                    end

                    entry = LibraryDependencies::Default::LoaderCacheEntry.match(line)

                    if entry
                        @directories << File.dirname(entry[2])
                    end

                    if !entry || !names.includes?(entry[1])
                        next
                    end

                    actual = LibraryDependencies.resolveTargetFile(root: root, path: entry[2])

                    if !actual
                        next
                    end

                    architecture = LibraryDependencies.elfArchitecture(path: actual, strict: true)

                    if !architecture
                        next
                    end

                    identity = {entry[1], architecture[0], architecture[1], architecture[2]}
                    expected = pending.delete(identity)

                    if expected && expected != actual
                        raise IO::Error.new(Default::IncorrectProvider % {entry[1].inspect, expected.inspect, actual.inspect})
                    end
                end

                if !header
                    raise IO::Error.new(Default::InvalidCache)
                end

                pending.each do |identity, path|
                    raise IO::Error.new(Default::MissingCache % {identity.first.inspect, path.inspect})
                end
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

        end
    end
end
