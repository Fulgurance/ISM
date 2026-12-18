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
            end

            def self.directory(info : Information)
                parts = [info.port, info.name, info.version, info.getEnabledPass.presence || Default::Final]
                raise ArgumentError.new(Default::Invalid) unless parts.all? { |p| safe?(p) }
                path = File.join(Ism.settings.rootPath, Path::InstallationCheckpointsDirectory)
                parts.each do |part|
                    raise IO::Error.new(Default::Invalid) if File.symlink?(path.rstrip('/'))
                    path = File.join(path, part)
                end
                raise IO::Error.new(Default::Invalid) if File.symlink?(path)
                path
            end

            def self.safe?(part : String)
                Default::Safe.matches?(part) && part != "." && part != ".."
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
            end

            def incompatible(previous : InstallationCheckpoint) : String?
                return Default::Invalid unless previous.completed == Default::Build && previous.current == Default::Prepare
                return Default::Invalid unless previous.identity == identity && previous.pass == pass && previous.seconds >= 0
                return Default::Invalid unless InstallationCheckpoint.safe?(previous.source) && previous.directories.values.all? { |v| InstallationCheckpoint.safe?(v) }
                return Default::Changed if steps.empty?
                (steps.keys | previous.steps.keys).each do |name|
                    next if name == "shared" || Default::LateSteps.includes?(name)
                    return Default::Method % name if previous.steps[name]? != steps[name]?
                end
                return Default::Changed if previous.steps["shared"]? != steps["shared"]?
                inputs.each { |reason, hash| return reason unless previous.inputs[reason]? == hash }
                return Default::Patches unless previous.patches == patches
                nil
            end

            def seal
                @integrity = ""
                @integrity = Digest::SHA512.hexdigest(toData)
            end

            def valid?
                recorded = @integrity
                seal
                recorded == @integrity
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
            end

            # Only remove our own cache files. Never follow a symlink or delete a complete workspace.
            def self.cleanObsolete
                base = File.join(Ism.settings.rootPath, Path::InstallationCheckpointsDirectory).rstrip('/')
                return unless Dir.exists?(base) && !File.symlink?(base)
                cleanLevel(base, Array(String).new)
            end

            private def self.cleanLevel(path : String, parts : Array(String))
                if parts.size < 4
                    Dir.each_child(path) do |part|
                        entry = File.join(path, part)
                        next unless safe?(part) && File.info?(entry, follow_symlinks: false).try(&.directory?)
                        cleanLevel(entry, parts + [part])
                    end
                    return
                end

                record = File.join(path, Default::Record)
                archive = File.join(path, Default::Archive)
                recipe = File.join(Ism.settings.rootPath, Path::SoftwaresDirectory, parts[0], parts[1], parts[2], Filename::Information)
                if File.file?(recipe) && File.file?(archive) && File.file?(record) && !File.symlink?(record)
                    saved = InstallationCheckpoint.readData(record) rescue nil
                    return if saved && saved.completed == Default::Build && saved.valid?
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
                end

                private def archive
                    File.join(@directory, Default::Archive)
                end

                # Invalidate before touching the target. A partial installation cannot be replayed.
                def discard
                    return unless Dir.exists?(@directory)
                    raise IO::Error.new(Default::Invalid) unless @directory == InstallationCheckpoint.directory(@target.information)
                    File.delete?(record)
                    File.delete?(archive)
                    @enabled = false
                end

                def resume(force : Bool) : Bool
                    if force
                        Core::Notification.runningProcess(Default::Discard) if File.exists?(record)
                        discard
                        return false
                    end
                    unless File.exists?(record)
                        discard if File.exists?(archive)
                        return false
                    end
                    return reject(Default::Invalid) unless File.file?(record) && !File.symlink?(record)
                    previous = InstallationCheckpoint.readData(record)
                    return reject(Default::Invalid) unless previous.valid?
                    if reason = InstallationCheckpoint.snapshot(@target, @api).incompatible(previous)
                        return reject(reason)
                    end
                    additions = previous.requests.map { |request| Ism.additionSource(request: request, owner: @target.information) }
                    return reject(Default::Sources) unless previous.inputs["additions"]? == additionDigest(additions)
                    return reject(Default::Invalid) unless File.file?(archive) && !File.symlink?(archive)
                    File.open(archive) do |input|
                        return reject(Default::Invalid) unless Digest::SHA512.new.update(input).hexfinal == previous.archiveDigest
                        input.rewind
                        @target.cleanWorkDirectoryPath
                        return reject(Default::Invalid) unless Ism.runSystemCommand(executable: Default::Tar,
                            arguments: ["-xf", "-", "--no-same-owner"], path: @target.workDirectoryPathNoChroot,
                            input: input, quiet: true).success?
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
                end

                private def additionDigest(additions : Array(Information))
                    Digest::SHA512.hexdigest(additions.map { |a| {a.fullVersionName, InstallationCheckpoint.digest(a.filePath), InstallationCheckpoint.digest(a.publicKeyFilePath)} }.inspect)
                end

                def start
                    return if @target.installerChecksums.empty?
                    Dir.mkdir_p(@directory, 0o700)
                    discard
                    @state = InstallationCheckpoint.snapshot(@target, @api)
                    @enabled = true
                    advance("", "setup")
                rescue
                    failed
                end

                def advance(completed : String, current : String)
                    return unless @enabled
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
                    return false unless Ism.runSystemCommand(executable: Default::Du, arguments: ["-sk", "--apparent-size", "."],
                        path: work, input: IO::Memory.new, capture: used, quiet: true).success?
                    return false unless Ism.runSystemCommand(executable: Default::Df, arguments: ["-Pk", "."],
                        path: @directory, input: IO::Memory.new, capture: free, quiet: true).success?
                    available = free.to_s.lines.last.split[-3].to_i64
                    available > used.to_s.split.first.to_i64 * 2 + Default::ReserveKiB
                end

                def save(duration : Time::Span)
                    return unless @enabled
                    state = @state.not_nil!
                    return failed unless state.patches == @target.information.appliedPatches
                    state.directories = @target.buildDirectoryNames
                    state.separateBuild = @target.buildDirectory
                    state.source = @target.mainSourceDirectoryName
                    state.seconds = duration.total_seconds.to_i
                    state.requests = @target.additionRequests
                    state.inputs["additions"] = additionDigest(state.requests.map { |request| Ism.additionSource(request: request, owner: @target.information) })
                    work = @target.workDirectoryPathNoChroot
                    return failed unless Dir.exists?(work) && !File.symlink?(work)
                    unless spaceAvailable(work)
                        discard
                        return Core::Notification.checkpointWarning(Default::LowSpace)
                    end
                    return failed unless Ism.runSystemCommand(executable: Default::Tar, arguments: ["-cf", archive, "--sparse", "."],
                        path: work, input: IO::Memory.new, quiet: true).success?
                    state.archiveDigest = InstallationCheckpoint.digest(archive)
                    advance(Default::Build, Default::Prepare)
                rescue
                    failed
                end

                private def failed
                    @enabled = false
                    discard
                    Core::Notification.checkpointWarning(Default::SaveFailed)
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
            end

            def self.checkpointWarning(message : String, reason : String? = nil)
                marker = Default::ProcessNotificationCharacters.colorize(Colour::Default::Amber)
                puts "#{marker} #{message}"
                runningSubProcess(Software::InstallationCheckpoint::Default::Reason + reason.colorize(Colour::Default::Amber).to_s) if reason
            end
        end
    end
end
