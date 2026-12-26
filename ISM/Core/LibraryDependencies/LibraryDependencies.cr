module ISM
    module Core
        class LibraryDependencies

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

                status = ISM::Log.run(command: ISM::Core::LibraryDependencies::Default::ReadelfCommand,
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
                    status = ISM::Log.run(command: ISM::Core::LibraryDependencies::Default::LoaderCacheCommand,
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
