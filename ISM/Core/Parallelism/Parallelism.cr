module ISM::Core::Parallelism

    alias D = Default
    alias Requirements = ISM::Software::BuildRequirements
    alias Fields = ISM::Software::BuildRequirements::Default
    alias Capacity = Tuple(Int32, Int32, Int64, Int64)

    def self.memoryPerJobValue(value : String)
        if value == D::Reset
            return CommandLine::Settings::Default::MemoryPerJob
        end

        Requirements.bytes(value: value)
        value
    rescue failure
        ISM::Error.propagate(failure)
    end

    def self.parallelismValue(value : String)
        unless D::Modes.includes?(value)
            raise ArgumentError.new(D::Invalid)
        end

        value
    rescue failure
        ISM::Error.propagate(failure)
    end

    def self.validate(settings)
        Requirements.bytes(value: settings.memoryPerJob)
        parallelismValue(value: settings.parallelism)
    rescue failure
        ISM::Error.propagate(failure)
    end

    def self.sample : Capacity?
        groups = Linux::Memory.groups
        total, available = Linux::Memory.sample(paths: groups)
        physical, logical = Linux::Processor.sample(paths: groups)

        {physical, logical, total, available}
    rescue IO::Error | ArgumentError | NilAssertionError | IndexError | OverflowError
        nil
    rescue failure
        ISM::Error.propagate(failure)
    end

    def self.calculate(settings, rules, capacity : Capacity?)
        validate(settings: settings)

        requested = settings.buildJobs(forTarget: false)
        manual = requested != D::Auto
        estimate = Requirements.bytes(value: settings.memoryPerJob)
        minimum = 0_i64
        maximum = D::MaxJobs
        mode = settings.parallelism

        rules.each do |rule|
            if value = rule[Fields::Memory]?
                estimate = Math.max(estimate, Requirements.bytes(value: value))
            end

            if value = rule[Fields::Minimum]?
                minimum = Math.max(minimum, Requirements.bytes(value: value))
            end

            if value = rule[Fields::Maximum]?
                maximum = Math.min(maximum, value.to_i)
            end

            if value = rule[Fields::Mode]?
                if value.downcase == D::Physical || mode == D::Auto
                    mode = value.downcase
                end
            end
        end

        unless capacity
            if minimum > 0
                raise IO::Error.new(D::UnknownMinimum)
            end

            return {1, D::Unknown, false}
        end

        cores, threads, total, available = capacity
        reserve = ((total * 15 + 99) // 100).clamp(D::GiB, 4_i64 * D::GiB)
        budget = Math.max(0_i64, available - reserve)

        if budget < minimum
            raise IO::Error.new(D::Shortage % {minimum, budget})
        end

        hard = Math.min(maximum, mode == D::Physical ? cores : threads)
        memory = Math.min(budget // estimate, hard.to_i64).to_i
        automatic = memory

        if mode == D::Auto && memory > cores
            # Keep extra headroom for simultaneous jobs on sibling threads.
            automatic = Math.max(cores, Math.min(memory, Math.min(hard.to_i64, budget // (estimate + estimate // 4)).to_i))
        end

        count = manual ? Math.min(requested.to_i, hard) : Math.max(1, automatic)
        reason = manual && requested.to_i > hard ? D::Capped % {requested, hard} : ""

        {count, reason, count > memory}
    rescue failure
        ISM::Error.propagate(failure)
    end

    def self.resolve(settings, rules = [] of Requirements::Rule)
        count, reason, warning = calculate(settings: settings, rules: rules, capacity: sample)

        unless reason.empty?
            STDERR.puts(reason)
        end

        if warning
            if token = InstallationOutput.taskToken
                InstallationOutput.signal(token: token, event: D::Event + count.to_s)
                accepted = STDIN.gets(chomp: true) == InstallationOutput::Default::KernelAcceptedReply
            else
                accepted = Notification.kernelResolutionAgreement(question: D::Question % count)
            end

            unless accepted
                raise IO::Error.new(D::Refused)
            end
        end

        count.to_s
    rescue failure
        ISM::Error.propagate(failure)
    end

end
