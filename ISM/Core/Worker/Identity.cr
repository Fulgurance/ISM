class ISM::Core::Worker

    class MissingRange < IO::Error
    end

    # Each active phase occupies a different slot in a dedicated subordinate ID range.
    def self.range(records : Array(String), count = Default::Phases.size)
        ranges = records.reject { |line| line.empty? || line.starts_with?('#') }.map do |line|
            owner, start, length = line.split(':', 3)
            {owner, start.to_i64, start.to_i64 + length.to_i64}
        end

        ranges.each do |owner, first, limit|
            unless owner == CommandLine::Default::Name && first >= Default::FirstSubordinate &&
                   limit <= Int32::MAX && limit - first >= count
                next
            end

            if ranges.count { |_, left, right| left < limit && right > first } == 1
                return first.to_i
            end
        end

        raise MissingRange.new(Default::NoRange)
    rescue failure
        ISM::Error.propagate(failure)
    end

    def self.identities(count = Default::Phases.size)
        Default::Subordinates.map do |path|
            info = File.info(path: path, follow_symlinks: false)

            unless info.file? && info.owner_id == "0" && (info.permissions.value & 0o022).zero?
                raise IO::Error.new(Default::NoRange)
            end

            range(records: File.read_lines(filename: path), count: count)
        end
    rescue failure : File::NotFoundError
        raise MissingRange.new(Default::NoRange)
    rescue failure
        ISM::Error.propagate(failure)
    end

    private def launch(phase, arguments)
        dedicated = Ism.buildSettings.processIsolation != Security::Policy::Default::Off

        Security.runAsSuperUser(validCondition: dedicated, propagate: true) do
            executable = Default::Launcher

            if dedicated
                uid, gid = Worker.identities
                slot = Default::Phases.index!(phase)
                utility = TaskWorkspace.cleanupUtility? || raise IO::Error.new(Default::MissingPrivilegesUtility)
                arguments = ["--reuid=#{uid + slot}", "--regid=#{gid + slot}", "--clear-groups", "--no-new-privs",
                             "--", executable, "--uid", Security::Default::Id.to_s, "--gid", Security::Default::Id.to_s] + arguments
                executable = utility
            end

            ISM::Core::Operation.launch(command: executable, args: arguments, clear_env: true, input: Process::Redirect::Pipe,
                        output: Process::Redirect::Pipe, error: STDERR, chdir: "/")
        end
    rescue failure
        ISM::Error.propagate(failure)
    end

end
