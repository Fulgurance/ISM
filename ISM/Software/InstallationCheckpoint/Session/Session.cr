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
                    if force || !Ism.buildSettings.compilationCheckpoints
                        if File.exists?(record)
                            Core::Notification.runningProcess(Default::Discard)
                        end
                        discard
                        return false
                    end
                    unless File.info?(record, follow_symlinks: false)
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

                    if previous.completed != Default::Build && previous.archiveDigest.empty?
                        return reject(Default::Changed)
                    end

                    unless File.file?(archive) && !File.symlink?(archive)
                        return reject(Default::Invalid)
                    end
                    File.open(archive) do |input|
                        unless Digest::SHA512.new.update(input).hexfinal == previous.archiveDigest
                            return reject(Default::Invalid)
                        end
                        if reason = InstallationCheckpoint.snapshot(@target, @api).incompatible(previous)
                            return reject(reason)
                        end

                        input.rewind
                        @target.cleanWorkDirectoryPath
                        Core::Worker.inventory(path: @target.hostWorkspacePath, operation: "restore", input: input)
                    end

                    unless previous.inventory == @target.workspaceInventory
                        raise IO::Error.new(Default::Invalid)
                    end

                    @target.restoreBuildState(state: previous)
                    @target.recordHandoff
                    @duration = previous.seconds.seconds
                    Core::Notification.resumingBuild(@duration)
                    true
                rescue failure
                    ISM::Error.propagate(failure)
                end

                private def reject(reason : String)
                    if reason == Default::Invalid
                        raise IO::Error.new(reason)
                    end

                    discard
                    Core::Notification.checkpointWarning(Default::Unavailable, reason)
                    false
                rescue ismFailure
                    ISM::Error.propagate(ismFailure)
                end

                def start
                    if !Ism.buildSettings.compilationCheckpoints || @target.installerChecksums.empty?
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
                private def spaceAvailable(inventory : String)
                    used = inventory.split.last.to_i64

                    capacity = begin
                        Core::Linux::Filesystem.capacity(path: @directory)
                    rescue IO::Error | OverflowError
                        return false
                    end

                    available = capacity.available // Core::Linux::Default::BytesPerKiB

                    available > (used // Core::Linux::Default::BytesPerKiB) * 2 + Default::ReserveKiB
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
                    state.directories = @target.buildEntries.to_a
                    state.trees = @target.workingTrees.to_a
                    state.source = @target.mainSourceDirectoryName
                    state.seconds = duration.total_seconds.to_i
                    work = @target.hostWorkspacePath

                    unless Dir.exists?(work) && !File.symlink?(work)
                        raise IO::Error.new(Default::Invalid)
                    end

                    state.inventory = @target.checkpointInventory

                    unless spaceAvailable(inventory: state.inventory)
                        discard
                        return Core::Notification.checkpointWarning(Default::LowSpace)
                    end

                    File.tempfile(prefix: ".build-", suffix: nil, dir: @directory) do |destination|
                        stream = IO::Digest.new(io: destination, digest_algorithm: Digest::SHA512.new, mode: IO::Digest::DigestMode::Write)
                        arguments = [state.inventory] + @target.checkpointTrees

                        Core::Worker.inventory(path: work, operation: "save", allowed: arguments, output: stream)
                        stream.flush
                        destination.fsync
                        state.archiveDigest = stream.final.hexstring
                        destination.rewind

                        unless Digest::SHA512.new.update(destination).hexfinal == state.archiveDigest
                            raise IO::Error.new(Default::Invalid)
                        end

                        destination.close
                        File.rename(old_filename: destination.path, new_filename: archive)
                    end

                    advance(Default::Build, Default::Prepare)
                rescue failure
                    ISM::Error.propagate(failure)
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
