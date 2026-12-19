# Iterative Tarjan. Each prerequisite component is emitted before its consumers.
module ISM::PlanGraph

    def self.components(edges : Array(Array(Int32)), &tick : ->)
        count = edges.size
        ids = Array.new(count, -1)
        low = Array.new(count, 0)
        live = Array.new(count, false)
        cursor = Array.new(count, 0)
        stack = [] of Int32
        path = [] of Int32
        result = [] of Array(Int32)
        serial = 0
        count.times do |root|
            next unless ids[root] < 0
            path << root
            until path.empty?
                v = path.last
                if ids[v] < 0
                    yield if serial % 64 == 0
                    ids[v] = low[v] = serial
                    serial += 1
                    stack << v
                    live[v] = true
                end
                if cursor[v] < edges[v].size
                    w = edges[v][cursor[v]]
                    cursor[v] += 1
                    if ids[w] < 0
                        path << w
                    elsif live[w]
                        low[v] = Math.min(low[v], ids[w])
                    end
                else
                    path.pop
                    if parent = path.last?
                        low[parent] = Math.min(low[parent], low[v])
                    end
                    if low[v] == ids[v]
                        group = [] of Int32
                        loop do
                            w = stack.pop
                            live[w] = false
                            group << w
                            break if w == v
                        end
                        result << group.sort!
                    end
                end
            end
        end
        result
    end

    # Preserve ISM's tree-size priority using packed reachability on the component DAG.
    def self.weights(edges, groups, &tick : ->)
        n = edges.size
        sizes = Array.new(n, 0)
        # Drop each mask after the last consumer has used it.
        uses = Array.new(n, 0)
        edges.each { |deps| deps.each { |w| uses[w] += 1 } }
        masks = Array(Array(UInt64)?).new(n, nil)
        groups.each_with_index do |group, index|
            yield if index % 64 == 0
            mask = Array.new((n + 63) // 64, 0_u64)
            group.each do |v|
                mask[v // 64] |= 1_u64 << (v % 64)
                edges[v].each do |w|
                    if previous = masks[w]
                        previous.each_with_index { |word, i| mask[i] |= word }
                    end
                    uses[w] -= 1
                    masks[w] = nil if uses[w] == 0
                end
            end
            size = mask.sum(&.popcount).to_i
            group.each do |v|
                sizes[v] = size
                masks[v] = mask if uses[v] > 0
            end
        end
        sizes
    end

    # Kahn with the same ordering as repeated left-to-right passes over the priority list.
    def self.order(edges, sizes, &tick : ->)
        n = edges.size
        priority = (0...n).to_a.sort_by { |i| sizes[i] }
        rank = Array.new(n, 0)
        priority.each_with_index { |v, i| rank[v] = i }
        rounds = Array.new(n, 0)
        remaining = edges.map(&.size)
        outgoing = Array.new(n) { [] of Int32 }
        ready = [] of Int32
        edges.each_with_index do |deps, v|
            ready << v if deps.empty?
            deps.each { |w| outgoing[w] << v }
        end
        i = 0
        while i < ready.size
            yield if i % 64 == 0
            v = ready[i]
            i += 1
            outgoing[v].each do |w|
                rounds[w] = Math.max(rounds[w], rounds[v] + (rank[w] < rank[v] ? 1 : 0))
                remaining[w] -= 1
                ready << w if remaining[w] == 0
            end
        end
        return nil if i != n
        buckets = Array.new((rounds.max? || 0) + 1) { [] of Int32 }
        priority.each { |v| buckets[rounds[v]] << v }
        buckets.flatten
    end
end
