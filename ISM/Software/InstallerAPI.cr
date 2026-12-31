module ISM

    class Software

        private def workspaceFile(path : String, link = false) : String
            if !path.starts_with?(Default::Separator) || path.split(Default::Separator).includes?(PatchInformation::Default::Parent)
                raise ArgumentError.new(Default::Refused + " " + path.inspect)
            end

            clean = File.expand_path(path).rstrip(Default::Separator)

            root = [workspacePath, stagingPath].map { |value| File.expand_path(value).rstrip(Default::Separator) }.find do |value|
                !value.empty? && (clean == value || clean.starts_with?(value + Default::Separator))
            end

            if !root
                raise ArgumentError.new(Default::Refused + " " + path.inspect)
            end

            cursor = clean

            loop do
                physical = handleChroot && !@analysisRoot ? File.join(Ism.hostSettings.targetPath, cursor) : cursor

                if File.symlink?(physical) && !(link && cursor == clean && cursor != root)
                    raise ArgumentError.new(Default::LinkRefused % {path.inspect, cursor.inspect})
                end

                if cursor == root
                    break
                end

                cursor = File.dirname(cursor)
            end

            return handleChroot && !@analysisRoot ? File.join(Ism.hostSettings.targetPath, clean) : clean
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        private def fileArgument(path : String, link = false, pattern = false)
            workspaceFile(path: path, link: link)

            if pattern && path.includes?(Default::Wildcard)
                if !Default::AllowedGlob.matches?(path)
                    raise ArgumentError.new(Default::Refused)
                end

                physical = handleChroot && !@analysisRoot ? File.join(Ism.hostSettings.targetPath, path) : path

                matches = Dir.glob(physical).sort.map do |match|
                    resolved = handleChroot && !@analysisRoot ? match.lchop(Ism.hostSettings.targetPath.rstrip(Default::Separator)) : match
                    workspaceFile(path: resolved, link: link)
                    resolved
                end

                if !matches.empty?
                    return Process.quote(matches)
                end
            end

            return Process.quote(path)
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        private def rewriteLines(path : String, &block : String, Int32 -> String)
            file = workspaceFile(path: path)
            data = SourceVerification.read(root: File.dirname(file), path: File.basename(file))

            updated = String.build do |output|
                data.each_line(chomp: false).with_index(1) do |line, index|
                    output << yield line, index
                end
            end

            if data != updated
                temporary = File.tempfile(dir: File.dirname(file))

                begin
                    temporary.print(updated)
                    temporary.close
                    File.chmod(temporary.path, File.info(file).permissions.value & 0o777)
                    File.rename(temporary.path, file)
                ensure
                    temporary.close
                    File.delete?(temporary.path)
                end
            end
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        def fileExtension(*, path : String)
            return ::Path.new(path).extension
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        def fileStem(*, path : String)
            return ::Path.new(path).stem
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        def pathNormalize(*, path : String)
            return ::Path.new(path).normalize.to_s
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        def pathAbsolute?(*, path : String)
            return ::Path.new(path).absolute?
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        def pathRelative?(*, path : String)
            return ::Path.new(path).relative?
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        def pathParts(*, path : String)
            return ::Path.new(path).parts
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        def pathParent(*, path : String)
            return ::Path.new(path).parent.to_s
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        def pathParents(*, path : String)
            return ::Path.new(path).parents.map(&.to_s)
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        def pathJoin(*, parts : Array(String))
            return File.join(parts)
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        def pathSibling(*, path : String, name : String)
            return ::Path.new(path).sibling(name).to_s
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        def pathRelativeTo(*, path : String, base : String)
            return ::Path.new(path).relative_to(base).to_s
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        def pathExpand(*, path : String, base : String)
            if !pathAbsolute?(path: base)
                raise ArgumentError.new(Default::Refused)
            end

            return ::Path.new(path).expand(base, home: false).to_s
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        private def scopedPath(path : String, type : Symbol) : String
            base = case type
                   when Default::Work then workspacePath
                   when Default::Source then sourcePath
                   when Default::Build then activeBuildPath
                   when Default::Staged then stagedPath
                   else raise ArgumentError.new(Default::Refused)
                   end

            value = File.join(base, path.lstrip(Default::Separator))

            if pathAbsolute?(path: path) && type != Default::Staged
                raise ArgumentError.new(Default::Refused)
            end

            workspaceFile(path: value, link: true)
            return value
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        private def scopedFile(path : String, type : Symbol, link = false)
            return workspaceFile(path: scopedPath(path: path, type: type), link: link)
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        private def regularFile(path : String, type : Symbol)
            file = scopedFile(path: path, type: type)

            if !File.file?(file)
                raise ArgumentError.new(Default::Refused)
            end

            return file
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        def isFile?(*, path : String, type : Symbol)
            return File.info?(scopedFile(path: path, type: type, link: true), follow_symlinks: false).try(&.file?) || false
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        def fileExists?(*, path : String, type : Symbol)
            return isFile?(path: path, type: type)
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        def dirExists?(*, path : String, type : Symbol)
            return isDir?(path: path, type: type)
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        def dirEmpty?(*, path : String, type : Symbol)
            return Dir.empty?(scopedFile(path: path, type: type))
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        def linkTarget(*, path : String, type : Symbol)
            return File.readlink(scopedFile(path: path, type: type, link: true))
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        def filePermissions(*, path : String, type : Symbol)
            return File.info(regularFile(path: path, type: type)).permissions.value
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        def fileModificationTime(*, path : String, type : Symbol)
            return File.info(regularFile(path: path, type: type)).modification_time
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        def fileEmpty?(*, path : String, type : Symbol)
            return File.empty?(regularFile(path: path, type: type))
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        def fileReadable?(*, path : String, type : Symbol)
            return File::Info.readable?(regularFile(path: path, type: type))
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        def fileExecutable?(*, path : String, type : Symbol)
            return File::Info.executable?(regularFile(path: path, type: type))
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        def fileWritable?(*, path : String, type : Symbol)
            return File::Info.writable?(regularFile(path: path, type: type))
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        def fileSize(*, path : String, type : Symbol)
            return File.size(regularFile(path: path, type: type))
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        def fileSame?(*, first : String, second : String, type : Symbol)
            return File.same?(regularFile(path: first, type: type), regularFile(path: second, type: type))
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        def fileSameContent?(*, first : String, second : String, type : Symbol)
            return File.same_content?(regularFile(path: first, type: type), regularFile(path: second, type: type))
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        def dirSymlinks(*, path : String, type : Symbol)
            return dirContent(path: scopedPath(path: path, type: type)).select do |entry|
                File.info(workspaceFile(path: entry, link: true), follow_symlinks: false).symlink?
            end
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        def dirFiles(*, path : String, type : Symbol)
            return dirContent(path: scopedPath(path: path, type: type)).select do |entry|
                File.info(workspaceFile(path: entry, link: true), follow_symlinks: false).file?
            end
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        def dirDirectories(*, path : String, type : Symbol)
            return dirContent(path: scopedPath(path: path, type: type)).select do |entry|
                File.info(workspaceFile(path: entry, link: true), follow_symlinks: false).directory?
            end
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        def dirEach(*, path : String, type : Symbol, &)
            dirContent(path: scopedPath(path: path, type: type)).each { |entry| yield entry }
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        def createHardLink(*, path : String, type : Symbol, target : String)
            createSymlink(target: scopedPath(path: target, type: type), path: scopedPath(path: path, type: type), type: :hardLink)
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        def moveDirectory(*, path : String, type : Symbol, destination : String)
            if !dirExists?(path: path, type: type)
                raise ArgumentError.new(Default::Refused)
            end

            moveFile(path: scopedPath(path: path, type: type), newPath: scopedPath(path: destination, type: type))
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        def stagedPath : String
            return File.join(stagingPath, targetPath).rstrip(Default::Separator) + Default::Separator
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        def pathDirectory(*, path : String)
            return File.dirname(path)
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        def pathBasename(*, path : String)
            return File.basename(path)
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        def activeOptionNames
            return @information.options.select(&.active).map(&.name)
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        def variableExists?(*, name : String)
            return !get(variable: name).empty?
        rescue ISM::Core::BuildEnvironment::Conflict
            return false
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        def linkerFlags
            settings = Hash(String, String).new

            if driver = @phaseLinker
                unless @information.passEnabled
                    BuildRequirements.applyLinker(settings: settings, flags: baseLinkerFlags, driver: driver)

                    return settings[Default::Linker]
                end
            end

            baseLinkerFlags
        rescue failure
            ISM::Error.propagate(failure)
        end

        private def baseLinkerFlags
            if variableExists?(name: Default::Linker)
                return get(variable: Default::Linker)
            end

            return String.new
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        private def checkedEntry(root : String, path : String)
            base = File.realpath(root)
            relative = path.lstrip(Default::Separator)

            if !LocalTools.safeRelative(path: relative)
                raise ArgumentError.new(Default::Refused)
            end

            entry = File.join(base, relative)
            parent = File.dirname(entry)

            while parent != base
                if File.symlink?(parent)
                    raise ArgumentError.new(Default::Refused)
                end

                parent = File.dirname(parent)
            end

            return entry
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        def pathExists?(*, path : String, type : Symbol)
            return !File.info?(scopedFile(path: path, type: type, link: true), follow_symlinks: false).nil?
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        private def stagedEntry(path : String, type : Symbol)
            prefix = stagingPath.rstrip(Default::Separator) + Default::Separator

            if type != :staged || !path.starts_with?(prefix)
                return scopedFile(path: path, type: type, link: true)
            end

            return checkedEntry(root: stagingPathNoChroot, path: path.lchop(prefix))
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        def isSymlink?(*, path : String, type : Symbol)
            return File.symlink?(stagedEntry(path: path, type: type))
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        def isDir?(*, path : String, type : Symbol)
            return File.info?(stagedEntry(path: path, type: type), follow_symlinks: false).try(&.directory?) || false
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        def discardStagedTimezone
            path = checkedEntry(root: stagingPathNoChroot, path: File.join(targetPath, Component::Managed::Default::TimeFile))
            File.delete?(path)
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        def dirMatch(*, path : String, pattern : String, type : Symbol)
            if type != :work || !LocalTools.safeRelative(path: path) || !LocalTools.safeRelative(path: pattern.gsub('*', 'x'))
                raise ArgumentError.new(Default::Refused)
            end

            entries = [checkedEntry(root: hostWorkspacePath, path: path)]

            pattern.split(Default::Separator).each do |part|
                entries = entries.flat_map do |parent|
                    if File.directory?(parent) && !File.symlink?(parent)
                        Dir.children(parent).select { |item| File.match?(part, item) }.map { |item| File.join(parent, item) }
                    else
                        [] of String
                    end
                end
            end

            return entries.reject { |entry| File.symlink?(entry) }.sort
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        private def commandSettings(environment : Hash(String, String))
            settings = environment.dup

            if settings.keys.any? { |key| Default::ForbiddenEnvironment.includes?(key) }
                raise ArgumentError.new(Default::Refused)
            end

            Default::JobsEnvironment.each do |key|
                settings[key] = buildJobs
            end

            @information.providedEnvironment.each do |variable|
                if variable.scope == ProvidedEnvironmentVariable::Default::Local
                    settings[variable.name] = variable.expand(@information).sub(ProvidedEnvironmentVariable::Default::SourceToken, sourcePath)
                end
            end

            if driver = @phaseLinker
                unless @information.passEnabled
                    flags = settings[Default::Linker]? || baseLinkerFlags

                    BuildRequirements.applyLinker(settings: settings, flags: flags, driver: driver)
                end
            end

            return settings
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        def runLocalTool(*, name : String, path : String, arguments = String.new, environment = Hash(String, String).new)
            tool = toolDeclaration(name: name)
            program = [localToolPath(name: name)]
            settings = commandSettings(environment)
            values = Process.parse_arguments(arguments)
            rules = LocalTools.sequences(@information.resources, name, @toolPhase)

            if @toolPhase == LocalTools::Default::Prepare
                checkBootstrap(operation: LocalTools::Default::Configure)
            end

            unless rules.empty? ? values.empty? : rules.any? { |rule| matchesSequence(rule, values) }
                raise ArgumentError.new(LocalTools::Default::ArgumentDenied % {name, @toolPhase})
            end

            if tool.has_key?(LocalTools::Default::Interpreter)
                program.unshift(get(variable: LocalTools::Default::PythonVariable))
            elsif tool[LocalTools::Default::Kind] == LocalTools::Default::ShellScript
                program.unshift(LocalTools::Default::Shell)
            end

            if !File.directory?(workspaceFile(path: path))
                raise ArgumentError.new(Default::Refused)
            end

            command = Process.quote(program + values)
            process = Ism.executeCommand(command: checkedCommand(command: command, path: path, api: {{@def.name.stringify}}, tool: name), path: path, environment: settings, installerOutput: true)

            if !process.success?
                ISM::Error.show(className: self.class.name, functionName: {{@def.name.stringify}}, errorTitle: ISM::Error::Default::ExecutionTitle,
                                error: ISM::Error::Default::ExecutionReason, failedProcess: process)
            end
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        def extraCxxFlags
            if variableExists?(name: Default::CxxFlags)
                return get(variable: Default::CxxFlags)
            end

            return String.new
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        private def checkBootstrap(operation : String)
            if @toolPhase == LocalTools::Default::Prepare
                tools = LocalTools.parse(lines: @information.resources[LocalTools::Default::Section]?)

                allowed = tools.values.any? do |tool|
                    tool[LocalTools::Default::BuildPhase]? == @toolPhase &&
                    tool[LocalTools::Default::PassField]?.try { |passes| BuildRequirements.list(value: passes).includes?(@information.getEnabledPass) } &&
                    tool[LocalTools::Default::CommandField].split.includes?(operation)
                end

                if !allowed
                    raise ArgumentError.new(LocalTools::Default::Rejected % operation)
                end
            end
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        private def validateBuildArguments(api : String, values : Array(String), path : String)
            case api
            when Default::CargoAPI
                if values != Default::FrozenBuild
                    raise ArgumentError.new(Default::Refused)
                end
            when Default::AutoconfAPI
                unless values.empty?
                    raise ArgumentError.new(Default::Refused)
                end
            when Default::AutoreconfAPI
                unless Default::Regenerate.includes?(values)
                    raise ArgumentError.new(Default::Refused)
                end
            when Default::QmakeAPI
                unless values.last? == sourcePath && Default::Projects.includes?(values[0...-1])
                    raise ArgumentError.new(Default::Refused)
                end
            when Default::MesonAPI
                if values.first? == Default::SetupAction
                    if values.select(&.starts_with?(Default::WrapFlag)) != [Default::NoFallback] ||
                       values.any? { |value| Default::MesonOverrides.matches?(value) }
                        raise ArgumentError.new(Default::Refused)
                    end
                elsif !Default::MesonActions.includes?(values)
                    raise ArgumentError.new(Default::Refused)
                end
            when Default::CmakeAPI
                if Default::CmakeActions.includes?(values.first?)
                    if values.size != 2 || !File.directory?(workspaceFile(path: values.last))
                        raise ArgumentError.new(Default::Refused)
                    end
                elsif values.any? { |value| Default::CmakeForbidden.matches?(value) }
                    raise ArgumentError.new(Default::Refused)
                end
            end
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        private def parallelArguments(arguments : String, path : String, ninja : Bool)
            limit = buildJobs.to_i
            jobs = limit
            reduced = false
            selected = false
            directory = false
            values = Process.parse_arguments(arguments)
            result = Array(String).new

            until values.empty?
                item = values.shift

                if match = Default::JobsOption.match(item)
                    number = match[1]? || values.shift?

                    if reduced || !number || !CommandLine::Settings::Default::JobNumber.matches?(number) || number.to_i > limit
                        raise ArgumentError.new(Default::Refused)
                    end

                    jobs = number.to_i
                    reduced = true
                    next
                end

                if ninja
                    if item != Default::InstallAction
                        raise ArgumentError.new(Default::Refused)
                    end
                elsif match = Default::MakeInput.match(item)
                    folder = Default::FolderOptions.includes?(match[1])
                    file = match[2]? || values.shift?

                    if !file || !LocalTools.safeRelative(path: file) || selected || directory
                        raise ArgumentError.new(Default::Refused)
                    end

                    actual = workspaceFile(path: File.join(path, file))

                    unless folder ? File.directory?(actual) : File.file?(actual)
                        raise ArgumentError.new(Default::Refused)
                    end

                    directory = folder
                    selected = !folder
                    result << (folder ? Default::ChangePath : Default::Makefile)
                    result << file
                    next
                elsif item.starts_with?('-') || Default::MakeOverride.matches?(item)
                    raise ArgumentError.new(Default::Refused)
                end

                result << item
            end

            return Process.quote([Default::JobsPrefix + jobs.to_s] + result)
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        getter commandKey = String.new
        @commandOccurrences = Hash(String, Int32).new(0)

        def startOperation(operation : String)
            @commandKey = Core::CallFilter::Default::Helpers.includes?(operation) ? Core::CallFilter::Default::Internal : String.new
        rescue failure
            ISM::Error.propagate(failure)
        end

        private def checkedCommand(command : String, path : String, api : String, tool : String? = nil)
            if Default::Operators.matches?(command)
                raise ArgumentError.new(Default::Refused)
            end

            parts = Process.parse_arguments(command)
            executable = parts.first

            if parts[1..].any? { |part| part.starts_with?('@') || Default::ForbiddenOptions.any? { |flag| part == flag || part.starts_with?(flag + "=") } }
                raise ArgumentError.new(Default::Refused)
            end

            validateBuildArguments(api, parts[1..], path)

            identifier = tool || api.lchop("run").rchop("Command")

            if !tool
                entry = @buildEntries.find { |key| key != Default::MainBuildDirectoryEntry && buildPath(entry: key) == path }

                if entry
                    identifier += "-#{entry}"
                end
            end

            key = "#{@toolPhase.upcase}/#{identifier}"

            @commandOccurrences[key] += 1
            occurrence = @commandOccurrences[key]

            if occurrence > 1
                key += ".#{occurrence}"
            end

            Core::CallFilter.authorised(grants: information.compilationGrants, key: key)

            @commandKey = key

            return Process.quote(parts)
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end
    end
end
