module ISM::Core::Linux::Processor

    def self.sample(paths : Array(String))
        list = File.read(filename: Default::Status).match(Default::Allowed).not_nil![1]
        processors = Set(Int32).new
        cores = Set(String).new

        list.split(',').each do |part|
            low, _, high = part.partition('-')
            last = high.empty? ? low.to_i : high.to_i

            low.to_i.upto(last) do |cpu|
                siblings = File.read(filename: Default::Siblings % cpu).strip

                if siblings.empty?
                    raise IO::Error.new(Default::Invalid)
                end

                processors.add(cpu)
                cores.add(siblings)
            end
        end

        limit = processors.size

        paths.each do |path|
            file = File.join(path, Default::Quota)

            unless File.exists?(file)
                next
            end

            quota, period = File.read(filename: file).split

            unless quota == Memory::Default::Unlimited
                limit = Math.min(limit.to_i64, Math.max(1_i64, quota.to_i64 // period.to_i64)).to_i
            end
        end

        if limit.zero?
            raise IO::Error.new(Default::Invalid)
        end

        {Math.min(cores.size, limit), limit}
    rescue failure
        ISM::Error.propagate(failure)
    end

end
