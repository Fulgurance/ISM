module ISM::Core::Linux::Memory

    def self.groups
        lines = File.read_lines(filename: Default::Membership)
        group = lines.find { |line| line.starts_with?(Default::Unified) }

        unless group && lines.size == 1
            raise IO::Error.new(Default::Invalid)
        end

        root = Default::Hierarchy
        current = File.join(root, group.lchop(Default::Unified)).rstrip('/')
        paths = [] of String

        until current == root
            unless current.starts_with?(root + "/") && File.directory?(current) && File.expand_path(current) == current
                raise IO::Error.new(Default::Invalid)
            end

            paths << current
            current = File.dirname(current)
        end

        paths << root
    rescue failure
        ISM::Error.propagate(failure)
    end

    def self.sample(paths : Array(String))
        data = File.read(filename: Default::Info)
        total = data.match(Default::Total).not_nil![1].to_i64 * 1024
        available = data.match(Default::Available).not_nil![1].to_i64 * 1024

        paths.each do |path|
            file = File.join(path, Default::Limit)

            unless File.exists?(file)
                next
            end

            value = File.read(filename: file).strip

            unless value == Default::Unlimited
                limit = value.to_i64
                used = File.read(filename: File.join(path, Default::Current)).strip.to_i64
                total = Math.min(total, limit)
                available = Math.min(available, Math.max(0_i64, limit - used))
            end
        end

        {total, available}
    rescue failure
        ISM::Error.propagate(failure)
    end

end
