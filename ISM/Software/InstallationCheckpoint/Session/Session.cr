module ISM
    class Software
        class InstallationCheckpoint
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
                    state.generatedTools = @target.generatedTools.dup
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
end
