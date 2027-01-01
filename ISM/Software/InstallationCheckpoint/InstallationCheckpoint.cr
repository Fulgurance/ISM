module ISM

    class Software

        @[Core::Data::JoinedFields]
        class InstallationCheckpoint

            include Core::Data::Exportable

            property identity = ""
            property pass = ""
            property completed = ""
            property current = ""
            property inputs = Hash(String, String).new
            property steps = Hash(String, String).new
            property integrity = ""
            property archiveDigest = ""
            property seconds = 0
            property trees = Array(String).new
            property inventory = ""
            property generatedTools = Hash(String, String).new
            property directories = Array(String).new
            property source = ""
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

                path = File.join(Ism.hostSettings.targetPath, Path::InstallationCheckpointsDirectory)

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
                state.inputs[Default::Sources] = Digest::SHA512.hexdigest({digest(info.filePath), digest(info.publicKeyFilePath), info.sourcesLink, target.sourceDigests.to_a.sort, target.sourceLimits.to_a.sort}.inspect)
                variables = Default::Variables.map { |name| ENV[name]? }

                settings = {api, BuildRequirements.linkerIdentity(software: info), info.compilationGrants, Ism.buildSettings.systemCallFiltering, Ism.measurementBackend, File.realpath(Ism.hostSettings.targetPath), Ism.hostSettings.toData, Ism.targetSystemInformation.toData,
                            variables, Ism.buildDigest(info, info.providerFingerprint), info.providerSelections.to_a.sort}
                targetSettings = File.join(Ism.hostSettings.targetPath, CommandLine::Settings::Default::SettingsFilePath)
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
                unless InstallationCheckpoint.safe?(previous.source) && (previous.directories + previous.trees).all? { |v| Software::Default::EntryPattern.matches?(v) }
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
                @integrity = Integrity.workspaceSignature(message: Default::Domain + toData)
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            def valid?
                recorded = @integrity
                @integrity = ""

                begin
                    Integrity.workspaceSignature(message: Default::Domain + toData, signature: recorded)
                    true
                ensure
                    @integrity = recorded
                end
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
                base = File.join(Ism.hostSettings.targetPath, Path::InstallationCheckpointsDirectory).rstrip('/')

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
                recipe = File.join(Ism.hostSettings.targetPath, Path::SoftwaresDirectory, parts[0], parts[1], parts[2], Filename::Information)

                if File.file?(recipe) && File.file?(archive) && File.file?(record) && !File.symlink?(record)
                    saved = InstallationCheckpoint.readData(record)

                    if saved.valid? && saved.completed == Default::Build
                        return
                    end
                end
                File.delete?(record)
                File.delete?(archive)
            rescue File::Error
                # An unavailable cache must not block ordinary software cleanup.
            rescue failure
                ISM::Error.propagate(failure)
            end

        end
    end
end
