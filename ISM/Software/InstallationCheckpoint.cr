module ISM
    class Software
        property installerChecksums = Hash(String, String).new

        def restoreBuildState(state : InstallationCheckpoint, additions : Array(Information))
            @buildDirectory = state.separateBuild
            @buildDirectoryNames = state.directories
            @mainSourceDirectoryName = state.source
            @additionRequests = state.requests
            @additions = additions
            @information.appliedPatches = state.patches
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        @[Core::Data::JoinedFields]
        class InstallationCheckpoint
            include Core::Data::Exportable

            module Default
                Record = "Checkpoint.inf"
                Archive = "Build.tar"
                LateSteps = %w(prepareInstallation recordInstallationInformation install recordNeededKernelOptions clean)
                Final = "Final"
                Build = "build"
                Prepare = "prepareInstallation"
                Invalid = "The saved build is incomplete or damaged"
                Changed = "The installer or build inputs have changed"
                Options = "The selected options have changed"
                Environment = "The build environment or system settings have changed"
                Dependencies = "The installed software or selected dependencies have changed"
                Patches = "The selected patches have changed"
                Sources = "The sources or their signing keys have changed"
                Resume = "Resuming previous installation"
                Discard = "Discarding previous installation progress"
                Unavailable = "Previous build cannot be reused"
                SaveFailed = "Could not save the build checkpoint. Continuing installation."
                Previous = "Last completed step: Build"
                Duration = "Previous build time: "
                Reason = "Reason: "
                LowSpace = "Insufficient free space for a build checkpoint. Continuing installation."
                Method = "The %s function has changed"
                Du = "/usr/bin/du"
                Df = "/usr/bin/df"
                ReserveKiB = 262144_i64
                Tar = "/usr/bin/tar"
                Safe = /\A[A-Za-z0-9_+.-]+\z/
                Variables = %w(PATH CC CXX AR AS LD NM RANLIB STRIP CFLAGS CXXFLAGS CPPFLAGS LDFLAGS MAKEFLAGS PKG_CONFIG_PATH CMAKE_PREFIX_PATH LANG LC_ALL SOURCE_DATE_EPOCH)
            end

            property identity = ""
            property pass = ""
            property completed = ""
            property current = ""
            property inputs = Hash(String, String).new
            property steps = Hash(String, String).new
            property integrity = ""
            property archiveDigest = ""
            property seconds = 0
            property separateBuild = false
            property directories = Hash(String, String).new
            property source = ""
            property requests = Array(String).new
            property patches = Array(PatchInformation::Applied).new

            def self.digest(path : String)
                File.open(path) { |file| Digest::SHA512.new.update(file).hexfinal }
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            def self.directory(info : Information)
                parts = [info.port, info.name, info.version, info.getEnabledPass.presence || Default::Final]

                unless parts.all? { |p| safe?(p) }
                    raise ArgumentError.new(Default::Invalid)
                end
                path = File.join(Ism.settings.rootPath, Path::InstallationCheckpointsDirectory)

                parts.each do |part|
                    if File.symlink?(path.rstrip('/'))
                        raise IO::Error.new(Default::Invalid)
                    end
                    path = File.join(path, part)
                end
                if File.symlink?(path)
                    raise IO::Error.new(Default::Invalid)
                end
                path
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            def self.safe?(part : String)
                Default::Safe.matches?(part) && part != "." && part != ".."
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            def self.snapshot(target : Software, api : String)
                info = target.information
                state = new
                state.identity = info.fullVersionName
                state.pass = info.getEnabledPass
                state.steps = target.installerChecksums
                state.inputs[Default::Options] = Digest::SHA512.hexdigest(info.options.map { |o| {o.name, o.active} }.inspect)
                state.inputs[Default::Sources] = Digest::SHA512.hexdigest({digest(info.filePath), digest(info.publicKeyFilePath), info.sourcesLink}.inspect)
                variables = Default::Variables.map { |name| ENV[name]? }
                settings = {api, File.realpath(Ism.settings.rootPath), Ism.settings.toData, Ism.targetSystemInformation.toData,
                            variables, Ism.buildDigest(info, info.providerFingerprint), info.providerSelections.to_a.sort}
                targetSettings = File.join(Ism.settings.rootPath, CommandLine::Settings::Default::SettingsFilePath)
                configuration = File.file?(targetSettings) ? digest(targetSettings) : ""
                state.inputs[Default::Environment] = Digest::SHA512.hexdigest({settings, configuration}.inspect)
                records = Ism.installedSoftwares.reverse.uniq(&.fullVersionName).sort_by(&.fullVersionName).map do |installed|
                    path = installed.installedFilePath
                    stat = File.info?(path)
                    {path, stat.try(&.size), stat.try(&.modification_time.to_unix_ns),
                     installed.buildEnvironmentDigest, installed.options.select(&.active).map(&.name).sort}
                end
                selection = {info.selectedDependencies, Ism.localRequirements(info), Ism.excludedRequirements(info), records}
                state.inputs[Default::Dependencies] = Digest::SHA512.hexdigest(selection.inspect)
                state.patches = PatchInformation.plan(software: info).map(&.record)
                state
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            def incompatible(previous : InstallationCheckpoint) : String?
                unless previous.completed == Default::Build && previous.current == Default::Prepare
                    return Default::Invalid
                end
                unless previous.identity == identity && previous.pass == pass && previous.seconds >= 0
                    return Default::Invalid
                end
                unless InstallationCheckpoint.safe?(previous.source) && previous.directories.values.all? { |v| InstallationCheckpoint.safe?(v) }
                    return Default::Invalid
                end
                if steps.empty?
                    return Default::Changed
                end
                (steps.keys | previous.steps.keys).each do |name|
                    if name == "shared" || Default::LateSteps.includes?(name)
                        next
                    end
                    if previous.steps[name]? != steps[name]?
                        return Default::Method % name
                    end
                end
                if previous.steps["shared"]? != steps["shared"]?
                    return Default::Changed
                end
                inputs.each { |reason, hash| 
                    unless previous.inputs[reason]? == hash
                        return reason
                    end
                 }
                unless previous.patches == patches
                    return Default::Patches
                end
                nil
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            def seal
                @integrity = ""
                @integrity = Digest::SHA512.hexdigest(toData)
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            def valid?
                recorded = @integrity
                seal
                recorded == @integrity
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            def write(directory : String)
                seal
                temp = File.tempfile(".progress-", nil, dir: directory)

                begin
                    temp.print(toData)
                    temp.flush
                    temp.fsync
                    temp.close
                    File.rename(temp.path, File.join(directory, Default::Record))
                ensure
                    temp.close
                    File.delete?(temp.path)
                end
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            # Only remove our own cache files. Never follow a symlink or delete a complete workspace.
            def self.cleanObsolete
                base = File.join(Ism.settings.rootPath, Path::InstallationCheckpointsDirectory).rstrip('/')

                unless Dir.exists?(base) && !File.symlink?(base)
                    return
                end
                cleanLevel(base, Array(String).new)
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            private def self.cleanLevel(path : String, parts : Array(String))
                if parts.size < 4
                    Dir.each_child(path) do |part|
                        entry = File.join(path, part)

                        unless safe?(part) && File.info?(entry, follow_symlinks: false).try(&.directory?)
                            next
                        end
                        cleanLevel(entry, parts + [part])
                    end
                    return
                end

                record = File.join(path, Default::Record)
                archive = File.join(path, Default::Archive)
                recipe = File.join(Ism.settings.rootPath, Path::SoftwaresDirectory, parts[0], parts[1], parts[2], Filename::Information)

                if File.file?(recipe) && File.file?(archive) && File.file?(record) && !File.symlink?(record)
                    saved = InstallationCheckpoint.readData(record) rescue nil

                    if saved && saved.completed == Default::Build && saved.valid?
                        return
                    end
                end
                File.delete?(record)
                File.delete?(archive)
            rescue File::Error
                # An unavailable cache must not block ordinary software cleanup.
            end

            class Session
                @directory : String
                @state : InstallationCheckpoint?
                @enabled = false
                getter duration = Time::Span.zero

                def initialize(@target : Software, @api : String)
                    @directory = InstallationCheckpoint.directory(@target.information)
                end

                private def record
                    File.join(@directory, Default::Record)
                rescue ismFailure
                    ISM::Error.propagate(ismFailure)
                end

                private def archive
                    File.join(@directory, Default::Archive)
                rescue ismFailure
                    ISM::Error.propagate(ismFailure)
                end

                # Invalidate before touching the target. A partial installation cannot be replayed.
                def discard
                    unless Dir.exists?(@directory)
                        return
                    end
                    unless @directory == InstallationCheckpoint.directory(@target.information)
                        raise IO::Error.new(Default::Invalid)
                    end
                    File.delete?(record)
                    File.delete?(archive)
                    @enabled = false
                rescue ismFailure
                    ISM::Error.propagate(ismFailure)
                end

                def resume(force : Bool) : Bool
                    if force
                        if File.exists?(record)
                            Core::Notification.runningProcess(Default::Discard)
                        end
                        discard
                        return false
                    end
                    unless File.exists?(record)
                        if File.exists?(archive)
                            discard
                        end
                        return false
                    end
                    unless File.file?(record) && !File.symlink?(record)
                        return reject(Default::Invalid)
                    end
                    previous = InstallationCheckpoint.readData(record)

                    unless previous.valid?
                        return reject(Default::Invalid)
                    end
                    if reason = InstallationCheckpoint.snapshot(@target, @api).incompatible(previous)
                        return reject(reason)
                    end
                    additions = previous.requests.map { |request| Ism.additionSource(request: request, owner: @target.information) }

                    unless previous.inputs["additions"]? == additionDigest(additions)
                        return reject(Default::Sources)
                    end
                    unless File.file?(archive) && !File.symlink?(archive)
                        return reject(Default::Invalid)
                    end
                    File.open(archive) do |input|
                        unless Digest::SHA512.new.update(input).hexfinal == previous.archiveDigest
                            return reject(Default::Invalid)
                        end
                        input.rewind
                        @target.cleanWorkDirectoryPath
                        unless Ism.runSystemCommand(executable: Default::Tar,
                            arguments: ["-xf", "-", "--no-same-owner"], path: @target.workPathNoChroot,
                            input: input, quiet: true).success?
                            return reject(Default::Invalid)
                        end
                    end
                    @target.restoreBuildState(previous, additions)
                    @duration = previous.seconds.seconds
                    Core::Notification.resumingBuild(@duration)
                    true
                rescue
                    reject(Default::Invalid)
                end

                private def reject(reason : String)
                    discard
                    Core::Notification.checkpointWarning(Default::Unavailable, reason)
                    false
                rescue ismFailure
                    ISM::Error.propagate(ismFailure)
                end

                private def additionDigest(additions : Array(Information))
                    Digest::SHA512.hexdigest(additions.map { |a| {a.fullVersionName, InstallationCheckpoint.digest(a.filePath), InstallationCheckpoint.digest(a.publicKeyFilePath)} }.inspect)
                rescue ismFailure
                    ISM::Error.propagate(ismFailure)
                end

                def start
                    if @target.installerChecksums.empty?
                        return
                    end
                    Dir.mkdir_p(@directory, 0o700)
                    discard
                    @state = InstallationCheckpoint.snapshot(@target, @api)
                    @enabled = true
                    advance("", "setup")
                rescue
                    failed
                end

                def advance(completed : String, current : String)
                    unless @enabled
                        return
                    end
                    state = @state.not_nil!
                    state.completed = completed
                    state.current = current
                    state.write(@directory)
                rescue
                    failed
                end

                # Leave room for staging on the same volume. Skip caching when the estimate is unavailable.
                private def spaceAvailable(work : String)
                    used = IO::Memory.new
                    free = IO::Memory.new

                    unless Ism.runSystemCommand(executable: Default::Du, arguments: ["-sk", "--apparent-size", "."],
                        path: work, input: IO::Memory.new, capture: used, quiet: true).success?
                        return false
                    end
                    unless Ism.runSystemCommand(executable: Default::Df, arguments: ["-Pk", "."],
                        path: @directory, input: IO::Memory.new, capture: free, quiet: true).success?
                        return false
                    end
                    available = free.to_s.lines.last.split[-3].to_i64
                    available > used.to_s.split.first.to_i64 * 2 + Default::ReserveKiB
                rescue ismFailure
                    ISM::Error.propagate(ismFailure)
                end

                def save(duration : Time::Span)
                    unless @enabled
                        return
                    end
                    state = @state.not_nil!

                    unless state.patches == @target.information.appliedPatches
                        return failed
                    end
                    state.patches = @target.information.appliedPatches
                    state.directories = @target.buildDirectoryNames
                    state.separateBuild = @target.buildDirectory
                    state.source = @target.mainSourceDirectoryName
                    state.seconds = duration.total_seconds.to_i
                    state.requests = @target.additionRequests
                    state.inputs["additions"] = additionDigest(state.requests.map { |request| Ism.additionSource(request: request, owner: @target.information) })
                    work = @target.workPathNoChroot

                    unless Dir.exists?(work) && !File.symlink?(work)
                        return failed
                    end
                    unless spaceAvailable(work)
                        discard
                        return Core::Notification.checkpointWarning(Default::LowSpace)
                    end
                    unless Ism.runSystemCommand(executable: Default::Tar, arguments: ["-cf", archive, "--sparse", "."],
                        path: work, input: IO::Memory.new, quiet: true).success?
                        return failed
                    end
                    state.archiveDigest = InstallationCheckpoint.digest(archive)
                    advance(Default::Build, Default::Prepare)
                rescue
                    failed
                end

                private def failed
                    @enabled = false
                    discard
                    Core::Notification.checkpointWarning(Default::SaveFailed)
                rescue ismFailure
                    ISM::Error.propagate(ismFailure)
                end
            end
        end
    end

    module Core
        module Notification
            def self.resumingBuild(duration : Time::Span)
                runningProcess(Software::InstallationCheckpoint::Default::Resume)
                runningSubProcess(Software::InstallationCheckpoint::Default::Previous)
                runningSubProcess(Software::InstallationCheckpoint::Default::Duration + installationDuration(duration).colorize(Colour::Default::Amber).to_s)
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            def self.checkpointWarning(message : String, reason : String? = nil)
                marker = Default::ProcessNotificationCharacters.colorize(Colour::Default::Amber)
                puts "#{marker} #{message}"
                if reason
                    runningSubProcess(Software::InstallationCheckpoint::Default::Reason + reason.colorize(Colour::Default::Amber).to_s)
                end
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end
        end
    end
end
