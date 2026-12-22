module ISM
    class Software
        module Default
            Work = :work
            Source = :source
            Build = :build
            Staged = :staged
            AllowedGlob = /\A[\/\w+.,{}*@:-]+\z/
            RootLinks = {"Glibc" => "ld-linux-x86-64.so.2", "Musl" => "ld-musl-x86_64.so.1"}
            LoaderLink = "/lib64/ld-lsb-x86-64.so.3"
            Write = "printf '%%s\\n' %s > %s"
            Unexpected = "Installer file operation failed at %s"
            Wildcard = '*'
            Refused = "Unauthorised installer path or operation"
            Separator = "/"
            KbuildPaths = {"KBUILD_PATH" => "kBuild", "KBUILD_DEVTOOLS" => "tools", "PATH_KBUILD" => "kBuild", "PATH_DEVTOOLS" => "tools"}
            Linker = "LDFLAGS"
            Worker = "CRYSTAL_WORKERS"
            CxxFlags = "CXXFLAGS"
            ForbiddenOptions = %w(--eval --plugin -fplugin -specs -wrapper --specs)
            MakeExecutable = "make"
            BuildFlag = "-E"
            CheckTool = "command -v -- %s >/dev/null 2>&1"
            Operators = /[\x00\r\n`]|\$\(/
            MissingHeading = "Required command unavailable"
            MissingCommand = "#{MissingHeading}\n\n    Software        %s\n    Phase           %s\n    Command         %s\n    API             %s"
        end

        private def workspaceFile(path : String, link = false) : String
            if !path.starts_with?(Default::Separator) || path.split(Default::Separator).includes?(PatchInformation::Default::Parent)
                raise ArgumentError.new(Default::Refused)
            end

            clean = File.expand_path(path)
            root = [workPath, stagingPath].map { |value| File.expand_path(value) }.find do |value|
                clean == value || clean.starts_with?(value + Default::Separator)
            end

            if !root
                raise ArgumentError.new(Default::Refused)
            end

            cursor = clean

            loop do
                physical = handleChroot ? File.join(Ism.settings.rootPath, cursor) : cursor

                if File.symlink?(physical) && !(link && cursor == clean && cursor != root)
                    raise ArgumentError.new(Default::Refused)
                end

                if cursor == root
                    break
                end

                cursor = File.dirname(cursor)
            end

            return handleChroot ? File.join(Ism.settings.rootPath, clean) : clean
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        private def fileArgument(path : String, link = false, pattern = false)
            workspaceFile(path: path, link: link)

            if pattern && path.includes?(Default::Wildcard)
                if !Default::AllowedGlob.matches?(path)
                    raise ArgumentError.new(Default::Refused)
                end

                physical = handleChroot ? File.join(Ism.settings.rootPath, path) : path
                matches = Dir.glob(physical).sort.map do |match|
                    resolved = handleChroot ? match.lchop(Ism.settings.rootPath.rstrip(Default::Separator)) : match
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
                   when Default::Work then workPath
                   when Default::Source then sourcePath
                   when Default::Build then buildPath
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
            return File.join(stagingPath, rootPath).rstrip(Default::Separator) + Default::Separator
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
            path = checkedEntry(root: stagingPathNoChroot, path: File.join(rootPath, Component::Managed::Default::TimeFile))
            File.delete?(path)
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        def dirMatch(*, path : String, pattern : String, type : Symbol)
            if type != :work || !LocalTools.safeRelative(path: path) || !LocalTools.safeRelative(path: pattern.gsub('*', 'x'))
                raise ArgumentError.new(Default::Refused)
            end

            entries = [checkedEntry(root: workPathNoChroot, path: path)]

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

        private def localEnvironment(name : String, environment : Hash(String, String))
            if name.empty?
                return environment
            end

            tool = toolDeclaration(name: name)

            if name != LocalTools::Default::EnvironmentName || tool[LocalTools::Default::Kind] != LocalTools::Default::Setup ||
               tool[LocalTools::Default::PathField] != LocalTools::Default::SetupFile
                raise ArgumentError.new(LocalTools::Default::Rejected % name)
            end

            SourceVerification.read(root: sourcePathNoChroot, path: LocalTools::Default::SetupFile)

            return environment.merge(Default::KbuildPaths.transform_values { |item| File.join(sourcePath, item) })
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        def runLocalTool(*, name : String, arguments = String.new, path = String.new, environment = Hash(String, String).new, environmentTool = String.new)
            tool = toolDeclaration(name: name)
            program = [localToolPath(name: name)]

            if tool[LocalTools::Default::Kind] == LocalTools::Default::ShellScript
                program.unshift(LocalTools::Default::Shell)
            end

            command = Process.quote(program) + " " + arguments
            settings = localEnvironment(name: environmentTool, environment: environment)
            process = Ism.runSystemCommand(command: checkedCommand(command: command, path: path, api: {{@def.name.stringify}}), path: path, environment: settings, installerOutput: true)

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
                    tool[LocalTools::Default::PassField]?.try { |passes| passes.split.includes?(@information.getEnabledPass) } &&
                    tool[LocalTools::Default::CommandField].split.includes?(operation)
                end

                if !allowed
                    raise ArgumentError.new(LocalTools::Default::Rejected % operation)
                end
            end
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        private def checkedCommand(command : String, path : String, api : String)
            if Default::Operators.matches?(command)
                raise ArgumentError.new(Default::Refused)
            end

            parts = Process.parse_arguments(command)
            executable = parts.first

            if parts[1..].any? { |part| part.starts_with?('@') || Default::ForbiddenOptions.any? { |flag| part == flag || part.starts_with?(flag + "=") } }
                raise ArgumentError.new(Default::Refused)
            end

            if executable == Default::MakeExecutable && parts[1..].any? { |part| part.starts_with?(Default::BuildFlag) }
                raise ArgumentError.new(Default::Refused)
            end

            status = Ism.runSystemCommand(command: Default::CheckTool % Process.quote(executable), path: path, quiet: true)

            if !status.success?
                raise IO::Error.new(Default::MissingCommand % {information.fullVersionName, @toolPhase, executable, api})
            end

            return Process.quote(parts)
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end
    end
end

class ISM::Software
    module Default
        Addition = :addition
        UpdateSetting = :update
        Removal = :removal
        InvalidRequest = "Configuration request rejected for %s"
    end

    def requestConfigurationAddition(*, path : String, keyword : String, value : String)
        requestSetting(path: path, keyword: keyword, value: value, operation: Default::Addition)
    rescue ismFailure
        ISM::Error.propagate(ismFailure)
    end

    def requestConfigurationUpdate(*, path : String, keyword : String, value : String)
        requestSetting(path: path, keyword: keyword, value: value, operation: Default::UpdateSetting)
    rescue ismFailure
        ISM::Error.propagate(ismFailure)
    end

    def requestConfigurationRemoval(*, path : String, keyword : String)
        requestSetting(path: path, keyword: keyword, value: nil, operation: Default::Removal)
    rescue ismFailure
        ISM::Error.propagate(ismFailure)
    end

    # Only the staged distribution may change here. Publication still checks
    # ownership and merges the defaults with the administrator's choices.
    private def requestSetting(*, path : String, keyword : String, value : String?, operation : Symbol)
        error = ArgumentError.new(Default::InvalidRequest % path.inspect)

        unless @toolPhase == LocalTools::Default::Stage && Configuration.safePath?(path: path)
            raise error
        end

        config = Configuration::Lifecycle.load(software: @information)
        file = config.try(&.files.find { |item| item.path == path })

        unless file && !file.grammar.scoped?
            raise error
        end

        candidates = file.entries.select { |item| item.keyword == keyword }
        entry = candidates.first?

        unless candidates.size == 1 && entry && !entry.multiple && !entry.secret? && entry.operations.includes?(operation.to_s)
            raise error
        end

        staged = regularFile(path: path, type: Default::Staged)
        before = Configuration::Lifecycle.safeRead(path: staged)
        parser = Configuration::Parser.open(file: file, text: before)
        parser.validate
        count = parser.occurrences(entry: entry).size

        unless count == (operation == Default::Addition ? 0 : 1)
            raise error
        end

        updated = parser.change(entry: entry, value: value)
        updated.validate

        if updated.text != before
            writeFile(path: scopedPath(path: path, type: Default::Staged), data: updated.text)
        end
    rescue ismFailure
        ISM::Error.propagate(ismFailure)
    end
end
