module ISM

    module Core

        # Reads ELF metadata without running the executable or its interpreter.
        def self.getLibraryDependenciesList(path : String) : Array(String)
            if ISM::Core::LibraryDependencies.elfArchitecture(path)
                return ISM::Core::LibraryDependencies.read([path])[path]?.try(&.needed) || [] of String
            end
            return [] of String
        end

        class LibraryDependencies

            module Default

                ReadelfCommand = "readelf"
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

                getter needed = Array(String).new
                property soname : String? = nil
                property rpath : String? = nil
                property runpath : String? = nil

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

            def initialize(root : String, @installed : Array(ISM::Software::Information))
                @root = File.realpath(root)
                @defaultDirectories = defaultDirectories
                loadLoaderCache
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
            end

            def self.read(paths : Array(String), strict : Bool = false) : Hash(String, ISM::Core::LibraryDependencies::Entry)
                result = Hash(String, ISM::Core::LibraryDependencies::Entry).new
                return result if paths.empty?

                output = IO::Memory.new
                errors = IO::Memory.new
                status = Process.run(ISM::Core::LibraryDependencies::Default::ReadelfCommand,
                    args: ISM::Core::LibraryDependencies::Default::ReadelfArguments + paths,
                    env: {ISM::Core::LibraryDependencies::Default::EnvironmentVariable => ISM::Core::LibraryDependencies::Default::InspectionLocale},
                    output: output, error: errors)
                if (strict && !errors.empty?) || (!status.success? && (strict || output.empty?))
                    raise IO::Error.new(ISM::Core::LibraryDependencies::Default::ReadelfFailedText % {paths.first, errors.to_s.strip})
                end

                pending = strict ? paths.to_set : Set(String).new
                current = paths.size == 1 ? paths.first : nil
                output.to_s.each_line do |line|
                    if line.starts_with?(ISM::Core::LibraryDependencies::Default::FileHeader)
                        current = line.lchop(ISM::Core::LibraryDependencies::Default::FileHeader)
                        if strict && !pending.includes?(current)
                            raise IO::Error.new(Default::IncompleteInspection % paths.first)
                        end
                    elsif current && strict && (line.starts_with?(Default::DynamicSectionHeader) || line == Default::NoDynamicSection)
                        pending.delete(current)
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
                    end
                end

                if !pending.empty?
                    raise IO::Error.new(Default::IncompleteInspection % pending.first)
                end

                return result
            end

            # Compare the names exported by each release before publishing any staged files.
            # Example: renaming libdemo.so.1.2 to libdemo.so.1.3 keeps the same libdemo.so.1.
            def self.compareSonames(installed : Array(String), incoming : Array(String))
                previous = libraryIdentities(paths: installed)
                staged = libraryIdentities(paths: incoming).values.to_set

                return previous.reject do |path, identity|
                    staged.includes?(identity)
                end
            end

            # Keep the path of every provider, including libraries with nonstandard filenames.
            # Example: a 32-bit object cannot replace the 64-bit library of the same name.
            private def self.libraryIdentities(paths : Array(String))
                identities = Hash(String, Default::LibraryIdentity).new

                inspectObjects(paths: paths) do |path, architecture, entry|
                    name = entry.soname
                    if name
                        elfClass, byteOrder, machine = architecture
                        identities[path] = {name, elfClass, byteOrder, machine}
                    end
                end

                return identities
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
            end

            def self.elfArchitecture(path : String, strict : Bool = false) : Tuple(UInt8, UInt8, UInt16)?
                return nil unless File.info?(path, follow_symlinks: false).try(&.file?)

                header = Bytes.new(20)
                flags = LibC::O_RDONLY | LibC::O_NOFOLLOW | LibC::O_NONBLOCK | LibC::O_CLOEXEC
                descriptor = LibC.open(path, flags)
                if descriptor < 0 && strict
                    raise IO::Error.new(Default::IncompleteInspection % path)
                end

                return nil if descriptor < 0

                input = IO::FileDescriptor.new(descriptor)
                begin
                    return nil unless input.info.file? && input.read_fully?(header)
                ensure
                    input.close
                end
                return nil unless header[0, 4] == ISM::Core::LibraryDependencies::Default::ElfMagic
                return nil unless header[4].in?(1, 2) && header[5].in?(1, 2)

                type = header[header[5] == 1 ? 16 : 17]
                return nil unless type.in?(ISM::Core::LibraryDependencies::Default::ExecutableObjectType,
                                           ISM::Core::LibraryDependencies::Default::DynamicObjectType)

                machine = header[18].to_u16 << 8 | header[19].to_u16
                return {header[4], header[5], machine}
            end

            private def architecture(path : String) : Tuple(UInt8, UInt8, UInt16)?
                return @architectures.fetch(path) { @architectures[path] = ISM::Core::LibraryDependencies.elfArchitecture(path) }
            end

            private def resolveLibrary(name : String, object : ISM::Core::LibraryDependencies::Entry,
                                       recordedPath : String, path : String) : String?
                wanted = architecture(path)
                return nil unless wanted
                if name.includes?(File::SEPARATOR)
                    resolved = resolveFile(name)
                    return resolved if resolved && architecture(resolved) == wanted
                    return nil
                end

                origin = File.dirname(recordedPath)
                search = object.runpath || object.rpath
                paths = [] of String
                if search
                    search.split(':').each do |directory|
                        expanded = directory.gsub(ISM::Core::LibraryDependencies::Default::OriginToken, origin)
                        if expanded.starts_with?(File::SEPARATOR) && !expanded.includes?('$')
                            paths << File.join(expanded, name)
                        end
                    end
                end
                paths.concat(@loaderCache[name])
                @defaultDirectories.each { |dir| paths << File.join(dir, name) }

                paths.each do |candidate|
                    if resolved = resolveFile(candidate)
                        return resolved if architecture(resolved) == wanted
                    end
                end
                return nil
            end

            # Resolves even absolute symlinks within the target root, including an offline installation.
            private def resolveFile(path : String) : String?
                return @filePaths.fetch(path) { @filePaths[path] = LibraryDependencies.resolveTargetFile(root: @root, path: path) }
            end

            def self.resolveTargetFile(root : String, path : String, followFinalLink : Bool = true) : String?
                return nil unless path.starts_with?(File::SEPARATOR)

                parts = path.split(File::SEPARATOR, remove_empty: true)
                resolved = [] of String
                examinedLinks = 0
                until parts.empty?
                    part = parts.shift
                    next if part == "."

                    if part == ".."
                        resolved.pop? # '..' at the target root stays inside that root.
                        next
                    end

                    candidate = File.join([root] + resolved + [part])
                    info = File.info?(candidate, follow_symlinks: false)
                    return nil unless info
                    if info.symlink?
                        if parts.empty? && !followFinalLink
                            return nil
                        end

                        examinedLinks += 1
                        return nil if examinedLinks > ISM::Core::LibraryDependencies::Default::LibraryPathLimit
                        target = File.readlink(candidate)
                        resolved.clear if target.starts_with?(File::SEPARATOR)
                        parts = target.split(File::SEPARATOR, remove_empty: true) + parts
                    else
                        resolved << part
                        return candidate if parts.empty? && info.file?
                        return nil unless info.directory?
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
