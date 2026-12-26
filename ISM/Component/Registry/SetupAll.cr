module ISM::Component
  class Registry
    private def initialValue(key, value)
      if @values.has_key?(key)
        return available(key: key).find { |id| id.compare(value, case_insensitive: true) == 0 }
      end

      provider = candidates(key: key).find do |item|
        item.fullName == value && !Ism.blocked?(software: item)
      end

      provider.try(&.fullName)
    rescue ismFailure
      ISM::Error.propagate(ismFailure)
    end

    private def setupRows(title, rows)
      View.title(label: title)
      puts

      rows.each do |key, text|
        label = key.lchop(Default::ComponentPrefix).colorize(Paint::Purple).to_s

        View.field(label: label, value: text, span: Default::PlanWidth)
      end
    rescue ismFailure
      ISM::Error.propagate(ismFailure)
    end

    def setupAll(automatic = false)
      keys = @definitions.keys.select { |key| key.starts_with?(Default::ComponentPrefix) }.sort

      original = pendingDefaults
      requests = original.dup

      if automatic
        keys = keys.select { |key| original.has_key?(key) }

        if keys.empty?
          return
        end
      end

      if keys.empty?
        raise ArgumentError.new(Default::NoPorts)
      end

      added = [] of Tuple(String, String)
      kept = [] of Tuple(String, String)
      changed = false

      keys.each do |key|
        defaults = @definitions[key][Default::InitialField]?

        if !defaults || hidden?(key: key) || selectionMode(key: key).automatic? || key == Storage::Default::FSKey
          next
        end

        previous = choices(key: key)
        pending = original[key]?
        baseline = pending.try(&.last) || [] of String

        if previous != baseline || (previous.empty? && File.exists?(path(key: key)))
          requests.delete(key)

          if automatic
            next
          end

          previous.each_with_index do |id, index|
            kept << {key, Default::InitialIndent + formatted(key: key, id: id, colour: Paint::White, qualifier: index == 0)}
          end

          next
        end

        requested = pending.try(&.first) || defaults
        selected = previous.dup
        missing = false

        requested.each do |value|
          if previous.any? { |id| id.downcase == value.downcase }
            next
          end

          if id = initialValue(key: key, value: value)
            selected << id
          else
            missing = true

            if automatic
              next
            end

            name = value.split(':').last

            added << {key, Default::InitialIndent + name + Default::Unavailable.colorize(Paint::Red).to_s}
          end
        end

        maximum = @definitions[key][Default::MaximumField].first.to_i?

        if selected.size < @definitions[key][Default::InitialMinimum].first.to_i || (maximum && selected.size > maximum)
          requests[key] = {requested, previous}
          next
        end

        if missing
          requests[key] = {requested, selected}
        else
          requests.delete(key)
        end

        if previous == selected
          next
        end

        saveSelection(key: key, previous: previous, nextSet: selected)
        changed = true

        (selected - previous).each_with_index do |id, index|
          text = formatted(key: key, id: id, colour: Paint::Green, qualifier: previous.empty? && index == 0)

          added << {key, Default::InitialMarker.colorize(Paint::Green).to_s + text}
        end
      end

      persistDefaults(requests: requests, original: original)

      if automatic && !changed
        return
      end

      setupRows(title: Default::InitialTitle, rows: added)

      unless kept.empty? || added.empty?
        setupRows(title: Default::KeptTitle, rows: kept)
      end

      if changed
        puts
        View.field(label: View::Default::Status, value: Default::Pending, colour: Paint::Amber, span: Default::PlanWidth)
        puts View::Default::Margin + View.hint(text: Default::ReviewSetup)
      else
        unless added.empty?
          puts
        end

        View.field(label: View::Default::Status, value: Default::Unchanged, colour: Paint::Green, span: Default::PlanWidth)
      end

      puts
    rescue ismFailure
      ISM::Error.propagate(ismFailure)
    end
  end
end
