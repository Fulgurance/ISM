module ISM

    module Core

        # Track old shared library files across one installation plan.
        # Example: the old inode can stay mapped after an atomic replacement.
        class LibraryRestarts

            module Default

                alias Identity = Tuple(UInt64, UInt64, UInt64)
                ProcessDirectory = "/proc"
                ProcessStatus = "stat"
                ProcessName = "comm"
                ProcessMappings = "maps"
                OwnMappings = "/proc/self/maps"
                ProbeMapping = /\A[0-9a-f]+-[0-9a-f]+ ---p [0-9a-f]+ ([0-9a-f]+):([0-9a-f]+) ([0-9]+) /
                ProcessNumber = /\A[0-9]+\z/
                ExecutableMapping = /\A[0-9a-f]+-[0-9a-f]+ ..x. [0-9a-f]+ ([0-9a-f]+):([0-9a-f]+) ([0-9]+) /
                StartTimeIndex = 19

            end

            class Report

                getter processes = Hash(Int64, Tuple(String, Array(String))).new
                property incomplete = false

            end

            @mappingIds = Hash(Default::Identity, Default::Identity).new
            @original = Hash(Default::Identity, Hash(String, String)).new
            @incomplete = false

            # Save the old file and the name that selected it before publication.
            # Example: libfoo.so.1 can switch from libfoo.so.1.7 to libfoo.so.1.8.
            def remember(path : String)
                resolved = LibraryDependencies.resolveTargetFile(root: "/", path: path)

                if !resolved || !LibraryDependencies.elfArchitecture(path: resolved)
                    return
                end

                identity = fileIdentity(path: resolved)

                if identity
                    @mappingIds[identity] ||= mappingIdentity(path: resolved, fallback: identity)
                    paths = @original[identity] ||= Hash(String, String).new
                    paths[path] = resolved
                end
            rescue IO::Error
                @incomplete = true
            end

            # Compare the device major, minor and inode with the corresponding /proc fields.
            # Example: equal inode numbers on different filesystems identify different files.
            private def fileIdentity(path : String) : Default::Identity?
                if LibC.stat(path, out information) != 0
                    return nil
                end

                number = information.st_dev.to_u64
                major = ((number >> 32) & 0xffff_f000) | ((number >> 8) & 0xfff)
                minor = ((number >> 12) & 0xffff_ff00) | (number & 0xff)
                return {major, minor, information.st_ino.to_u64}
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            # Overlay filesystems can expose a different device to mmap than to stat.
            # Example: read the kernel's mapping ID without reading or executing a mapped byte.
            private def mappingIdentity(path : String, fallback : Default::Identity) : Default::Identity
                flags = LibC::O_RDONLY | LibC::O_NOFOLLOW | LibC::O_NONBLOCK | LibC::O_CLOEXEC
                descriptor = LibC.open(path, flags)

                if descriptor >= 0
                    begin
                        identity = probeIdentity(descriptor: descriptor)

                        if identity
                            return identity
                        end
                    ensure
                        LibC.close(descriptor)
                    end
                end

                @incomplete = true
                return fallback
            rescue IO::Error
                @incomplete = true
                return fallback
            end

            # Match the address of a temporary no-access mapping and release it on every exit.
            # Example: a merged filesystem may use device 00:26 in maps and 00:27 in stat.
            private def probeIdentity(descriptor : Int32) : Default::Identity?
                pointer = LibC.mmap(nil, 1, LibC::PROT_NONE, LibC::MAP_PRIVATE, descriptor, 0)

                if pointer == LibC::MAP_FAILED
                    return nil
                end

                begin
                    prefix = "#{pointer.address.to_s(16)}-"

                    File.each_line(Default::OwnMappings) do |line|
                        if line.starts_with?(prefix)
                            fields = Default::ProbeMapping.match(line)

                            if fields
                                return {fields[1].to_u64(16), fields[2].to_u64(16), fields[3].to_u64}
                            end
                        end
                    end
                ensure
                    LibC.munmap(pointer, 1)
                end

                return nil
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            # Check final destinations once. Ignore a link recreated with the same target.
            # Example: a second installation in this plan may restore the original provider.
            private def changedLibraries
                changed = Hash(Default::Identity, String).new

                @original.each do |identity, paths|
                    paths.each do |path, resolved|
                        if fileIdentity(path: path) != identity
                            changed[@mappingIds[identity]] = resolved
                            break
                        end
                    end
                end

                return changed
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            # Inspect the live system once after publication and obsolete library cleanup.
            # Example: a build under /mnt/ism must never report processes on the host.
            def report(root : String) : Report
                result = Report.new

                if root != "/"
                    return result
                end

                result.incomplete = @incomplete
                changed = changedLibraries

                if !changed.empty?
                    Security.runAsSuperUser do
                        scanProcesses(changed: changed, result: result)
                    end
                end

                return result
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            # Ignore the generated task and its parent CLI because both are about to exit.
            # Example: list the web server while leaving restart decisions to the user.
            private def scanProcesses(changed, result : Report)
                task = Process.pid
                commandLine = Process.ppid

                Dir.each_child(Default::ProcessDirectory) do |entry|
                    if !Default::ProcessNumber.matches?(entry)
                        next
                    end

                    pid = entry.to_i64

                    if pid != task && pid != commandLine
                        inspectProcess(pid: pid, changed: changed, result: result)
                    end
                end
            rescue IO::Error
                result.incomplete = true
            end

            # Verify that the PID still belongs to the same process after reading its maps.
            # Example: a short-lived compiler can disappear between these reads.
            private def inspectProcess(pid : Int64, changed, result : Report)
                directory = File.join(Default::ProcessDirectory, pid.to_s)
                started = startTime(directory: directory)
                libraries = mappedLibraries(directory: directory, changed: changed)

                if libraries.empty?
                    return
                end

                name = File.read(File.join(directory, Default::ProcessName)).chomp.scrub

                if started && started == startTime(directory: directory)
                    result.processes[pid] = {name, libraries.to_a.sort}
                end
            rescue IO::Error
                if directory && Dir.exists?(directory)
                    result.incomplete = true
                end
            end

            # Field 22 follows the process name, which can itself contain spaces or parentheses.
            # Example: parse the fields after the final closing parenthesis in /proc/42/stat.
            private def startTime(directory : String) : String?
                status = File.read(File.join(directory, Default::ProcessStatus))
                return status.rpartition(')').last.split[Default::StartTimeIndex]?
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            # Match executable file mappings without trusting the displayed pathname.
            # Example: several mapped segments of a deleted library produce one result.
            private def mappedLibraries(directory : String, changed) : Set(String)
                libraries = Set(String).new

                File.each_line(File.join(directory, Default::ProcessMappings)) do |line|
                    fields = Default::ExecutableMapping.match(line)

                    if !fields
                        next
                    end

                    identity = {fields[1].to_u64(16), fields[2].to_u64(16), fields[3].to_u64}
                    path = changed[identity]?

                    if path
                        libraries << path
                    end
                end

                return libraries
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

        end

        # Manage public libraries through the same staged files and ownership records as the installer.
        # Example: a downgrade selects libdemo.so.1.2 even while libdemo.so.1.8 still exists.
        class LibraryProviders

            module Default

                alias Identity = LibraryDependencies::Default::LibraryIdentity
                LibraryName = /\A(?:lib|ld-)[^\/\s]*\.so(?:\.[^\/\s]+)*\z/
                AmbiguousProvider = "Several staged files provide %s. Supply an explicit runtime link."
                InvalidLink = "The staged runtime link %s does not select the expected library %s."
                ProviderConflict = "Cannot replace the active shared library %s owned by %s."
                UnmanagedLink = "Cannot replace the unmanaged runtime path %s."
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
            def stage(root : String, stagedRoot : String, files : Array(String), previous, retained)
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
                    checkOwnership(root: root, link: link, recorded: recorded, previous: previous, owners: owners)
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
            private def checkOwnership(root : String, link : String, recorded : String, previous, owners)
                active = LibraryDependencies.resolveTargetFile(root: root, path: link)
                paths = [link, recorded]

                if active
                    paths << active.lchop(root.rstrip('/'))
                end

                paths.each do |path|
                    owner = owners[path]?

                    if owner
                        raise IO::Error.new(Default::ProviderConflict % {path.inspect, owner})
                    end
                end

                provider = File.join(root, recorded.lchop('/'))

                if link != recorded && File.info?(provider, follow_symlinks: false) && !previous.has_key?(recorded)
                    raise IO::Error.new(Default::UnmanagedLink % recorded.inspect)
                end

                destination = File.join(root, link.lchop('/'))

                if !File.info?(destination, follow_symlinks: false) || previous.has_key?(link)
                    return
                end

                raise IO::Error.new(Default::UnmanagedLink % link.inspect)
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

        # Reads ELF metadata without running the executable or its interpreter.
        def self.getLibraryDependenciesList(path : String) : Array(String)
            if ISM::Core::LibraryDependencies.elfArchitecture(path)
                return ISM::Core::LibraryDependencies.read([path])[path]?.try(&.needed) || [] of String
            end
            return [] of String
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        class LibraryDependencies

            module Default

                ReadelfCommand = "readelf"
                RuntimeArguments = ["--wide", "--file-header", "--dynamic", "--version-info", "--"]
                ExecutableHeader = /^\s*Type:\s+EXEC\b|\(FLAGS_1\).*\bPIE\b/
                InvalidProvider = "%s requires %s, but %s is not a loadable shared library."
                VersionSource = /Version:\s+\d+\s+File:\s+(.+?)\s+Cnt:/
                StrongVersion = /Name:\s+(\S+)\s+Flags:\s+none\s+Version:/
                VersionDefinition = /Rev:\s+\d+.*?\s+Name:\s+(\S+)/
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
                ReadelfArguments = ["--wide", "--dynamic", "--"]
                DynamicObjectType = 3
                ExecutableObjectType = 2
                ElfMagic = Bytes[0x7f, 0x45, 0x4c, 0x46]
                BatchSize = 96
                FileHeader = "File: "
                DynamicEntry = /\((NEEDED|SONAME|RPATH|RUNPATH)\).*?\[([^\]]+)\]/
                DynamicSectionHeader = "Dynamic section at offset "
                NoDynamicSection = "There is no dynamic section in this file."
                IncompleteInspection = "Incomplete ELF inspection for %s"
                SonameTag = "SONAME"
                alias LibraryIdentity = Tuple(String, UInt8, UInt8, UInt16)
                NeededTag = "NEEDED"
                RuntimeSearchPathTag = "RUNPATH"
                LoaderCacheCommand = "ldconfig"
                LoaderCachePath = "etc/ld.so.cache"
                LoaderCacheArguments = ["-p", "-C"]
                LoaderCacheEntry = /^\s*(\S+)\s+\([^)]*\)\s+=>\s+(\/\S+)\s*$/
                DefaultDirectories = ["/lib", "/usr/lib", "/lib64", "/usr/lib64"]
                MuslSearchPathPattern = "etc/ld-musl-*.path"
                SearchPathSeparator = /[:\n]/
                OriginToken = /\$\{ORIGIN\}|\$ORIGIN\b/
                EnvironmentVariable = "LC_ALL"
                InspectionLocale = "C"
                ReadelfFailedText = "Could not read ELF dependencies for %s: %s"
                LibraryPathLimit = 40

            end

            class Entry

                property loadable = true
                getter definitions = Set(String).new
                getter requirements = Hash(String, Array(String)).new
                getter needed = Array(String).new
                property soname : String? = nil
                property rpath : String? = nil
                property runpath : String? = nil

            end

            class RuntimeReport

                getter problems = Set(String).new
                getter warnings = Set(String).new

            end

            @owned = Hash(String, Array(ISM::Software::Information)).new do |hash, path|
                hash[path] = [] of ISM::Software::Information
            end
            @filePaths = Hash(String, String?).new
            @architectures = Hash(String, Tuple(UInt8, UInt8, UInt16)?).new

            @loaderCache = Hash(String, Array(String)).new do |hash, name|
                hash[name] = [] of String
            end
            @defaultDirectories : Array(String)

            @root : String

            @root : String

            def initialize(root : String, @installed : Array(ISM::Software::Information))
                @root = ISM::Error.guard { File.realpath(root) }
                @defaultDirectories = defaultDirectories
                ISM::Error.guard { loadLoaderCache }
            end

            # An edge maps an installed library owner to the packages whose ELF objects load it.
            def reverseDependencies : Hash(String, Array(ISM::Software::Information))
                objects = Hash(String, Array(Tuple(String, ISM::Software::Information))).new do |hash, path|
                    hash[path] = [] of Tuple(String, ISM::Software::Information)
                end
                @installed.each do |software|
                    software.installedFilePaths.each do |recordedPath|
                        if path = resolveFile(recordedPath)
                            if architecture(path)
                                objects[path] << {recordedPath, software}
                                @owned[path] << software
                            end
                        end
                    end
                end

                result = Hash(String, Array(ISM::Software::Information)).new do |hash, provider|
                    hash[provider] = [] of ISM::Software::Information
                end
                objects.keys.each_slice(ISM::Core::LibraryDependencies::Default::BatchSize) do |paths|
                    ISM::Core::LibraryDependencies.read(paths).each do |path, object|
                        objects[path].each do |recordedPath, consumer|
                            object.needed.each do |name|
                                if library = resolveLibrary(name: name, object: object, recordedPath: recordedPath, path: path)
                                    if providers = @owned[library]?
                                        providers.each do |provider|
                                            if provider.fullVersionName != consumer.fullVersionName
                                                result[provider.fullVersionName] << consumer
                                            end
                                        end
                                    end
                                end
                            end
                        end
                    end
                end

                result.each_value { |consumers| consumers.uniq!(&.fullVersionName) }
                return result
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            def self.read(paths : Array(String), strict : Bool = false, versions : Bool = false) : Hash(String, ISM::Core::LibraryDependencies::Entry)
                result = Hash(String, ISM::Core::LibraryDependencies::Entry).new

                if paths.empty?
                    return result
                end

                output = IO::Memory.new
                errors = IO::Memory.new
                arguments = versions ? Default::RuntimeArguments : Default::ReadelfArguments
                status = Process.run(ISM::Core::LibraryDependencies::Default::ReadelfCommand,
                    args: arguments + paths,
                    env: {ISM::Core::LibraryDependencies::Default::EnvironmentVariable => ISM::Core::LibraryDependencies::Default::InspectionLocale},
                    output: output, error: errors)
                if (strict && !errors.empty?) || (!status.success? && (strict || output.empty?))
                    raise IO::Error.new(ISM::Core::LibraryDependencies::Default::ReadelfFailedText % {paths.first, errors.to_s.strip})
                end

                pending = strict ? paths.to_set : Set(String).new
                provider = String.new
                current = paths.size == 1 ? paths.first : nil

                output.to_s.each_line do |line|
                    if line.starts_with?(ISM::Core::LibraryDependencies::Default::FileHeader)
                        provider = String.new
                        current = line.lchop(ISM::Core::LibraryDependencies::Default::FileHeader)

                        if strict && !pending.includes?(current)
                            raise IO::Error.new(Default::IncompleteInspection % paths.first)
                        end
                    elsif current && strict && (line.starts_with?(Default::DynamicSectionHeader) || line == Default::NoDynamicSection)
                        pending.delete(current)
                        if versions && line == Default::NoDynamicSection
                            data = result[current] ||= Entry.new
                            data.loadable = false
                        end
                    elsif current && (entry = ISM::Core::LibraryDependencies::Default::DynamicEntry.match(line))
                        data = result[current] ||= ISM::Core::LibraryDependencies::Entry.new

                        case entry[1]
                        when ISM::Core::LibraryDependencies::Default::SonameTag
                            data.soname = entry[2]
                        when ISM::Core::LibraryDependencies::Default::NeededTag
                            data.needed << entry[2]
                        when ISM::Core::LibraryDependencies::Default::RuntimeSearchPathTag
                            data.runpath = entry[2]
                        else
                            data.rpath = entry[2]
                        end
                    elsif versions && current
                        data = result[current] ||= Entry.new

                        if Default::ExecutableHeader.matches?(line)
                            data.loadable = false
                        else
                            provider = readVersionLine(line: line, provider: provider, data: data)
                        end
                    end
                end

                if !pending.empty?
                    raise IO::Error.new(Default::IncompleteInspection % pending.first)
                end

                return result
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            # Associate each strong version requirement with its own library.
            # Example: GLIBC_2.34 belongs to libc.so.6 in the version needs section.
            private def self.readVersionLine(line : String, provider : String, data : Entry) : String
                source = Default::VersionSource.match(line)

                if source
                    return source[1]
                end

                definition = Default::VersionDefinition.match(line)

                if definition
                    data.definitions << definition[1]
                elsif !provider.empty?
                    requirement = Default::StrongVersion.match(line)

                    if requirement
                        names = data.requirements[provider] ||= Array(String).new
                        names << requirement[1]
                    end
                end

                return provider
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            # Compare the names exported by each release before publishing any staged files.
            # Example: renaming libdemo.so.1.2 to libdemo.so.1.3 keeps the same libdemo.so.1.
            def self.compareSonames(installed : Array(String), incoming : Array(String),
                                    restarts : LibraryRestarts? = nil)
                previous = libraryIdentities(paths: installed)
                staged = libraryIdentities(paths: incoming).values.to_set

                # Include unconventional names, for example a plugin with a SONAME but no .so suffix.
                if restarts
                    previous.each_key do |path|
                        if !CommandLine::Default::SharedLibraryPath.matches?(File.basename(path))
                            restarts.remember(path: path)
                        end
                    end
                end

                return previous.reject do |path, identity|
                    staged.includes?(identity)
                end
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            # Keep the path of every provider, including libraries with nonstandard filenames.
            # Example: a 32-bit object cannot replace the 64-bit library of the same name.
            def self.libraryIdentities(paths : Array(String))
                identities = Hash(String, Default::LibraryIdentity).new

                inspectObjects(paths: paths) do |path, architecture, entry|
                    name = entry.soname

                    if name
                        elfClass, byteOrder, machine = architecture
                        identities[path] = {name, elfClass, byteOrder, machine}
                    end
                end

                return identities
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            # Read dynamic tags in bounded groups without executing installed programs.
            # Example: reject a partial readelf result instead of treating it as an empty dependency list.
            def self.inspectObjects(paths : Array(String), &)
                paths.each_slice(Default::BatchSize) do |batch|
                    objects = Hash(String, Tuple(UInt8, UInt8, UInt16)).new

                    batch.each do |path|
                        architecture = elfArchitecture(path: path, strict: true)

                        if architecture
                            objects[path] = architecture
                        end
                    end

                    read(paths: objects.keys, strict: true).each do |path, entry|
                        yield path, objects[path], entry
                    end
                end
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            def self.elfArchitecture(path : String, strict : Bool = false) : Tuple(UInt8, UInt8, UInt16)?
                unless File.info?(path, follow_symlinks: false).try(&.file?)
                    return nil
                end

                header = Bytes.new(20)
                flags = LibC::O_RDONLY | LibC::O_NOFOLLOW | LibC::O_NONBLOCK | LibC::O_CLOEXEC
                descriptor = LibC.open(path, flags)

                if descriptor < 0 && strict
                    raise IO::Error.new(Default::IncompleteInspection % path)
                end

                if descriptor < 0
                    return nil
                end

                input = IO::FileDescriptor.new(descriptor)

                begin
                    unless input.info.file? && input.read_fully?(header)
                        return nil
                    end
                ensure
                    input.close
                end
                unless header[0, 4] == ISM::Core::LibraryDependencies::Default::ElfMagic
                    return nil
                end
                unless header[4].in?(1, 2) && header[5].in?(1, 2)
                    return nil
                end

                type = header[header[5] == 1 ? 16 : 17]

                unless type.in?(ISM::Core::LibraryDependencies::Default::ExecutableObjectType,
                                           ISM::Core::LibraryDependencies::Default::DynamicObjectType)
                    return nil
                end

                machine = header[18].to_u16 << 8 | header[19].to_u16
                return {header[4], header[5], machine}
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            # Walk installed executables first, then inspect any remaining standalone libraries.
            # Example: two independent programs may use different versions of libdemo.
            def runtimeReport : RuntimeReport
                report = RuntimeReport.new
                retired = Set(String).new
                owners = runtimeOwners(retired: retired, report: report)
                entries = runtimeEntries(paths: owners.keys, report: report)
                visited = Set(String).new
                roots = entries.keys.sort_by { |path| entries[path].soname ? 1 : 0 }

                roots.each do |path|
                    if !visited.includes?(path)
                        inspectChain(start: path, owners: owners, entries: entries, retired: retired,
                                     visited: visited, report: report)
                    end
                end

                return report
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            # Resolve aliases in the target and keep a single owner label per object.
            # Example: /lib/libdemo.so.1 can point into /usr/lib on an offline target.
            private def runtimeOwners(retired : Set(String), report : RuntimeReport)
                owners = Hash(String, String).new
                guard = Software::SecurityMetadata::MountGuard.new(root: @root, reportSkippedMounts: false)

                @installed.each do |software|
                    if software.name.empty?
                        report.problems << Default::InvalidRecord
                        next
                    end

                    label = software.colouredFullVersionName

                    software.installedFiles.each do |file|
                        path = resolveFile(path: file.path)

                        if !path
                            if file.checksum.to_s.starts_with?("sha512:")
                                context = Default::RuntimeContext % {label, file.path.inspect}
                                report.problems << (Default::MissingObject % context)
                            end
                            next
                        end

                        if !guard.allowsMetadata?(path: path)
                            next
                        end

                        if file.retiredSoname
                            retired << path
                        end

                        if architecture(path: path)
                            owners[path] ||= label
                        elsif !File::Info.readable?(path) && File::Info.executable?(path)
                            report.problems << (Default::MissingObject % (Default::RuntimeContext % {label, file.path.inspect}))
                        end
                    end
                end

                return owners
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            # Bound each readelf invocation and reject incomplete batches.
            # Example: a missing reader prevents automatic retirement.
            private def runtimeEntries(paths : Array(String), report : RuntimeReport)
                entries = Hash(String, Entry).new

                paths.each_slice(Default::BatchSize) do |batch|
                    begin
                        entries.merge!(LibraryDependencies.read(paths: batch, strict: true, versions: true))
                    rescue exception : IO::Error
                        report.problems << (Default::IncompleteRuntime % exception.message.to_s.inspect)
                        if exception.is_a?(File::NotFoundError)
                            break
                        end
                    end
                end
                return entries
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            # Expand the search path relative to the object that declared it.
            # Example: $ORIGIN/../lib beside /opt/demo/bin points into /opt/demo/lib.
            private def runtimeDirectories(search : String?, recordedPath : String) : Array(String)
                directories = Array(String).new

                if search
                    search.split(':').each do |directory|
                        expanded = directory.gsub(Default::OriginToken, File.dirname(recordedPath))

                        if expanded.starts_with?(File::SEPARATOR) && !expanded.includes?('$')
                            directories << expanded
                        end
                    end
                end
                return directories
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            # Visit each provider once per chain. Only RPATH is inherited by descendants.
            # Example: a linked library can itself require a missing library.
            private def inspectChain(start : String, owners, entries, retired, visited, report : RuntimeReport)
                pending = Deque(Tuple(String, Array(String))).new
                pending << {start, Array(String).new}
                seen = Set(String).new
                families = Hash(String, String).new
                origin = Default::RuntimeContext % {owners[start], targetName(path: start).inspect}

                until pending.empty?
                    path, inherited = pending.shift

                    if !seen.add?(path)
                        next
                    end

                    visited << path
                    object = entries[path]
                    recorded = targetName(path: path)
                    context = Default::RuntimeContext % {owners[path]? || owners[start], recorded.inspect}
                    children = inherited

                    if object.rpath && !object.runpath
                        children = runtimeDirectories(search: object.rpath, recordedPath: recorded) + inherited
                    end

                    object.needed.each do |name|
                        provider = resolveLibrary(name: name, object: object, recordedPath: recorded,
                                                  path: path, inherited: inherited)
                        if !provider
                            report.problems << (Default::MissingLibrary % {context, name.inspect})
                            next
                        end

                        if !entries.has_key?(provider)
                            entries.merge!(runtimeEntries(paths: [provider], report: report))
                        end

                        library = entries[provider]?

                        if !library
                            report.problems << (Default::MissingObject % targetName(path: provider).inspect)
                            next
                        end

                        if !library.loadable
                            report.problems << (Default::InvalidProvider % {context, name.inspect, targetName(path: provider).inspect})
                            next
                        end

                        checkProvider(context: context, name: name, provider: provider, library: library,
                                      consumer: object, report: report)
                        if retired.includes?(provider)
                            report.warnings << (Default::OldLibrary % {context, targetName(path: provider).inspect})
                        end

                        checkFamily(origin: origin, name: library.soname || name, families: families, report: report)
                        pending << {provider, children}
                    end
                end
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            # Verify provider identity and the strong versions requested by the consumer.
            # Example: a libdemo.so.1 link may incorrectly point to libdemo.so.2.
            private def checkProvider(context : String, name : String, provider : String, library : Entry,
                                      consumer : Entry, report : RuntimeReport)
                actual = library.soname
                location = targetName(path: provider).inspect

                if actual && !name.includes?(File::SEPARATOR) && actual != name
                    report.problems << (Default::WrongName % {context, name.inspect, location, actual.inspect})
                end

                versions = consumer.requirements[name]?

                if versions
                    versions.each do |version|
                        if !library.definitions.includes?(version)
                            report.problems << (Default::MissingVersion % {context, version.inspect, name.inspect, location})
                        end
                    end
                end
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            # Flag multiple versions only when they can enter the same process.
            # Example: a program requests libdemo.so.2 while another dependency requests libdemo.so.1.
            private def checkFamily(origin : String, name : String, families, report : RuntimeReport)
                match = Default::LibraryFamily.match(name)

                if !match
                    return
                end

                first = families[match[1]] ||= name

                if first != name
                    report.warnings << (Default::MixedLibraries % {origin, first.inspect, name.inspect})
                end
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            # Display the path seen inside the installed system.
            # Example: /mnt/ism/usr/bin/demo becomes /usr/bin/demo.
            private def targetName(path : String) : String
                return path.lchop(@root.rstrip(File::SEPARATOR))
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            private def architecture(path : String) : Tuple(UInt8, UInt8, UInt16)?
                return @architectures.fetch(path) { @architectures[path] = ISM::Core::LibraryDependencies.elfArchitecture(path) }
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            private def resolveLibrary(name : String, object : ISM::Core::LibraryDependencies::Entry,
                                       recordedPath : String, path : String, inherited : Array(String) = Array(String).new) : String?
                wanted = architecture(path)

                unless wanted
                    return nil
                end
                name = name.gsub(Default::OriginToken, File.dirname(recordedPath))

                if name.includes?(File::SEPARATOR)
                    resolved = resolveFile(name)

                    if resolved && architecture(resolved) == wanted
                        return resolved
                    end
                    return nil
                end

                directories = runtimeDirectories(search: object.runpath || object.rpath, recordedPath: recordedPath)

                if !object.runpath
                    directories.concat(inherited)
                end

                paths = directories.map { |directory| File.join(directory, name) }
                paths.concat(@loaderCache[name])
                @defaultDirectories.each { |dir| paths << File.join(dir, name) }

                paths.each do |candidate|
                    if resolved = resolveFile(candidate)
                        if architecture(resolved) == wanted
                            return resolved
                        end
                    end
                end
                return nil
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            # Resolves even absolute symlinks within the target root, including an offline installation.
            private def resolveFile(path : String) : String?
                return @filePaths.fetch(path) { @filePaths[path] = LibraryDependencies.resolveTargetFile(root: @root, path: path) }
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            def self.resolveTargetFile(root : String, path : String, followFinalLink : Bool = true) : String?
                unless path.starts_with?(File::SEPARATOR)
                    return nil
                end

                parts = path.split(File::SEPARATOR, remove_empty: true)
                resolved = [] of String
                examinedLinks = 0

                until parts.empty?
                    part = parts.shift

                    if part == "."
                        next
                    end

                    if part == ".."
                        resolved.pop? # '..' at the target root stays inside that root.
                        next
                    end

                    candidate = File.join([root] + resolved + [part])
                    info = File.info?(candidate, follow_symlinks: false)

                    unless info
                        return nil
                    end
                    if info.symlink?
                        if parts.empty? && !followFinalLink
                            return nil
                        end

                        examinedLinks += 1
                        if examinedLinks > ISM::Core::LibraryDependencies::Default::LibraryPathLimit
                            return nil
                        end
                        target = File.readlink(candidate)

                        if target.starts_with?(File::SEPARATOR)
                            resolved.clear
                        end
                        parts = target.split(File::SEPARATOR, remove_empty: true) + parts
                    else
                        resolved << part
                        if parts.empty? && info.file?
                            return candidate
                        end
                        unless info.directory?
                            return nil
                        end
                    end
                end
                return nil
            rescue File::Error
                return nil
            end

            private def defaultDirectories : Array(String)
                paths = Dir.glob(File.join(@root, ISM::Core::LibraryDependencies::Default::MuslSearchPathPattern))

                if paths.size == 1
                    targetPath = paths.first.lchop(@root.rstrip(File::SEPARATOR))

                    if resolved = resolveFile(targetPath)
                        return File.read(resolved).split(ISM::Core::LibraryDependencies::Default::SearchPathSeparator).map(&.strip)
                            .select { |directory| directory.starts_with?(File::SEPARATOR) }
                    end
                end
                return ISM::Core::LibraryDependencies::Default::DefaultDirectories
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            private def loadLoaderCache
                cache = File.join(File::SEPARATOR_STRING, ISM::Core::LibraryDependencies::Default::LoaderCachePath)

                if resolved = resolveFile(cache)
                    output = IO::Memory.new
                    status = Process.run(ISM::Core::LibraryDependencies::Default::LoaderCacheCommand,
                        args: ISM::Core::LibraryDependencies::Default::LoaderCacheArguments + [resolved],
                        output: output, error: Process::Redirect::Close)
                    if status.success?
                        output.to_s.each_line do |line|
                            if entry = ISM::Core::LibraryDependencies::Default::LoaderCacheEntry.match(line)
                                @loaderCache[entry[1]] << entry[2]
                            end
                        end
                    end
                end
            rescue File::NotFoundError
                # musl and a minimal bootstrap image may not provide an ldconfig cache reader.
            end

        end

    end

end
