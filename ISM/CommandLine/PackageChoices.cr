require "set"

module ISM

    module PackageChoices

        module Default

            ExclusiveDependenciesConflictPrefix = "%s declares mutually exclusive dependencies: %s"

        end

        alias ProviderGroup = Tuple(String, Array(String))

        # Finds mutually exclusive options requested for one build.
        # Example: requesting both "Systemd" and "Openrc" in the same group
        # returns their names even if enabling the later option disabled the first.
        def self.optionConflict(groups : Array(Array(String)), requested : Set(String)) : Array(String)?
            groups.each do |group|
                choices = group.uniq.select { |option| requested.includes?(option) }

                if choices.size > 1
                    return choices
                end
            end

            return nil
        end

        # Validates provider groups against the packages that would coexist.
        # Example: an installed OpenRC blocks a planned systemd in the same group.
        def self.providerConflict(groups : Array(ProviderGroup), present : Set(String),
                                  planned : Set(String), workers : Int32 = System.cpu_count.clamp(1, 4).to_i32,
                                  minimumParallelGroups : Int32 = 128) : String?
            workerCount = {workers, 4, groups.size}.min

            if workerCount < 2 || groups.size < minimumParallelGroups
                return scanProviderGroups(groups, 0, groups.size, present, planned)
            end

            batchSize = (groups.size + workerCount - 1) // workerCount
            batches = Array(Tuple(Thread, Array(String))).new
            start = 0

            while start < groups.size
                stop = Math.min(start + batchSize, groups.size)
                batches << startProviderCheck(groups, start, stop, present, planned)
                start = stop
            end

            # Join every worker and report the first conflict in input order.
            conflict = nil
            error = nil

            batches.each do |thread, result|
                begin
                    thread.join
                    conflict ||= result.first?
                rescue exception
                    error ||= exception
                end
            end

            if error
                raise error
            end

            return conflict
        end

        # Starts a worker with its own result buffer and a fixed read-only range.
        # Example: the worker for 0...32 checks only the first 32 groups.
        private def self.startProviderCheck(groups : Array(ProviderGroup), start : Int32, stop : Int32,
                                            present : Set(String), planned : Set(String)) : Tuple(Thread, Array(String))
            result = Array(String).new
            thread = Thread.new do
                if conflict = scanProviderGroups(groups, start, stop, present, planned)
                    result << conflict
                end
            end

            return {thread, result}
        end

        # Finds the first conflicting group in a range without modifying the plan.
        # Example: an unrelated installed group is ignored until its owner or
        # one of its conflicting providers is part of the current plan.
        private def self.scanProviderGroups(groups : Array(ProviderGroup), start : Int32, stop : Int32,
                                            present : Set(String), planned : Set(String)) : String?
            (start...stop).each do |index|
                owner, group = groups[index]
                choices = group.uniq.select { |provider| present.includes?(provider) }

                if choices.size > 1 && (planned.includes?(owner) || choices.any? { |provider| planned.includes?(provider) })
                    return (ISM::PackageChoices::Default::ExclusiveDependenciesConflictPrefix % {owner, choices.join(" and ")})
                end
            end

            return nil
        end

    end

end
