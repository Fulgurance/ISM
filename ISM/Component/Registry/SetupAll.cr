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

    def setupAll
      keys = @definitions.keys.select { |key| key.starts_with?(Default::ComponentPrefix) }.sort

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

        if !previous.empty? || File.exists?(path(key: key))
          previous.each_with_index do |id, index|
            kept << {key, Default::InitialIndent + formatted(key: key, id: id, colour: Paint::White, qualifier: index == 0)}
          end

          next
        end

        selected = [] of String

        defaults.each do |value|
          if id = initialValue(key: key, value: value)
            selected << id
          else
            name = value.split(':').last

            added << {key, Default::InitialIndent + name + Default::Unavailable.colorize(Paint::Red).to_s}
          end
        end

        if selected.empty? || selected.size < @definitions[key][Default::InitialMinimum].first.to_i
          next
        end

        saveSelection(key: key, previous: previous, nextSet: selected)
        changed = true

        selected.each_with_index do |id, index|
          text = formatted(key: key, id: id, colour: Paint::Green, qualifier: index == 0)

          added << {key, Default::InitialMarker.colorize(Paint::Green).to_s + text}
        end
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
