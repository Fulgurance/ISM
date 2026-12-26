require "compress/gzip"

module ISM::Log::Rotation
    private def self.directory(path : String, mode : Int32)
        unless File.info?(path, follow_symlinks: false)
            begin
                Dir.mkdir(path: path, mode: mode)
            rescue File::AlreadyExistsError
                # Another reader may have created the same date directory.
            end
        end

        info = File.info(path, follow_symlinks: false)

        unless info.directory? && info.owner_id == "0" && info.permissions.value & 0o022 == 0 && File.realpath(path) == path
            raise IO::Error.new(Default::Invalid)
        end
    rescue failure
        ISM::Error.propagate(failure)
    end

    def self.prepare(root : String, day : String)
        sessions = File.join(root, Default::Sessions)
        folder = File.join(sessions, day)

        unless Dir.exists?(Default::Parent)
            directory(path: Default::Parent, mode: 0o755)
        end

        directory(path: root, mode: 0o755)
        directory(path: sessions, mode: 0o700)
        directory(path: folder, mode: 0o700)
        maintain(sessions: sessions)
        folder
    rescue failure
        ISM::Error.propagate(failure)
    end

    private def self.compress(path : String)
        archive = path + Default::Gzip

        File.tempfile(dir: File.dirname(path)) do |file|
            Compress::Gzip::Writer.open(file) do |writer|
                File.open(path) { |source| IO.copy(source, writer) }
            end
            file.fsync
            File.rename(file.path, archive)
            File.delete(path)
        ensure
            File.delete?(file.path)
        end
    rescue failure
        ISM::Error.propagate(failure)
    end

    # Only touch closed, private sessions. A journal pins its original evidence.
    private def self.maintain(sessions : String)
        File.open(File.join(sessions, ".rotation"), "a", perm: 0o600) do |lock|
            lock.flock_exclusive

            pinned = Set(String).new

            Dir.glob(File.join(Storage::Default::State, "*-" + Storage::Default::Journal)).each do |journal|
                if id = Hash(String, String).from_json(File.read(journal))["session"]?
                    pinned << id
                end
            end

            total = 0_i64
            candidates = [] of Tuple(String, Int64, Bool)

            Dir.glob(File.join(sessions, "*", "*")).sort.each do |folder|
                id = folder.lchop(sessions + "/")

                unless Default::Id.matches?(id) && File.realpath(folder) == folder
                    next
                end

                contents = Dir.children(folder).map { |entry| File.join(folder, entry) }
                size = contents.sum(0_i64) { |entry| File.info(entry, follow_symlinks: false).size }
                total += size
                info = File.join(folder, Default::Information)

                if pinned.includes?(id) || !File.file?(info)
                    next
                end

                File.open(info) do |handle|
                    begin
                        handle.flock_exclusive(blocking: false)
                    rescue IO::Error
                        next
                    end

                    age = Time.utc - handle.info.modification_time
                    success = handle.gets_to_end.ends_with?("    exitCode: 0\n")
                    expired = age > (success ? Default::SuccessAge : Default::FailureAge)

                    if !expired && age > Default::CompressAge
                        {Default::Output, Default::Events}.each do |name|
                            path = File.join(folder, name)

                            if File.file?(path)
                                before = File.size(path)

                                compress(path: path)

                                delta = File.size(path + Default::Gzip) - before
                                total += delta
                                size += delta
                            end
                        end
                    end

                    candidates << {folder, size, expired}
                end
            end

            candidates.sort_by { |folder, _, expired| {expired ? 0 : 1, folder} }.each do |folder, size, expired|
                if expired || total >= Default::Budget
                    FileUtils.rm_r(path: folder)

                    total -= size
                end
            end
        end
    rescue
        STDERR.puts Default::RetentionWarning
    end
end
