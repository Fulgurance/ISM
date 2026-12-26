module ISM::Component
  class Registry

    alias View = Core::Interface
    alias Paint = Core::Colour::Default
    alias Keys = Managed::Default

    @localeNames = Hash(String, String).new

    def localeNames(lines)
      records = lines.each_slice(4).map { |row| row.first(3).map { |part| part.partition(':')[2].strip } }.to_a
      @localeNames[Keys::DefaultLocale] = Keys::DefaultLocale.rchop(Keys::LocaleSuffix)
      grouped = records.group_by { |row| row.first.split(/[_.]/).first }

      grouped.each do |code, variants|
        language = Default::Languages[code]? || variants.map(&.[1]).reject(&.empty?).min_by?(&.size) || code

        variants.each do |row|
          id, _, region = row
          modifier = id.partition('@')[2].capitalize
          words = [language, Default::Regions.fetch(region, region), modifier]
          name = words.map { |word| word.gsub("&", "and").gsub(Default::WordBreak, "-").strip('-') }.reject(&.empty?).join("/")
          @localeNames[id] = name
        end
      end
      @localeNames.keys.group_by { |id| @localeNames[id].downcase }.each_value do |ids|
        if ids.size > 1
          ids.each { |id| @localeNames[id] += "/" + id.partition('.')[0] }
        end
      end
    rescue ismFailure
      ISM::Error.propagate(ismFailure)
    end

    private def readable(key, id)
      if key == Keys::Language
        return @localeNames.fetch(id, id)
      end

      short = id.split(':').last

      if id.includes?(':') && candidates(key).any? { |provider| provider.name == short && provider.fullName != id }
        return id
      end
      short
    rescue ismFailure
      ISM::Error.propagate(ismFailure)
    end

    private def available(key)
      if key == Keys::Language && !choices(Keys::Library).empty? && !localeGenerator?
        return [Keys::DefaultLocale]
      end
      @values[key]? || candidates(key).map(&.fullName).uniq.sort
    rescue ismFailure
      ISM::Error.propagate(ismFailure)
    end

    private def userChoice(key, query)
      unless key == Keys::Language
        return query
      end

      requested = query.downcase.rchop("-" + Keys::UTF8.downcase)
      id = available(key).find { |entry| readable(key, entry).downcase == requested }
      id || raise ArgumentError.new(Default::UnknownValue % {query, Keys::LanguageRole})
    rescue ismFailure
      ISM::Error.propagate(ismFailure)
    end

    private def formatted(key, id, colour, qualifier = false)
      suffix = ""

      if key == Keys::Architecture
        suffix = Default::AbiLabel
      elsif qualifier && supportsDefault?(key: key)
        suffix = Default::DefaultLabel
      end

      text = readable(key, id).colorize(colour).to_s

      unless suffix.empty?
        text += suffix.colorize(Paint::Amber).to_s
      end
      text
    rescue ismFailure
      ISM::Error.propagate(ismFailure)
    end

    private def searchValues(key, query)
      unless Keys::Supported.has_key?(key)
        raise ArgumentError.new(Default::Unsupported)
      end

      if query.blank?
        raise ArgumentError.new(Default::EmptyQuery)
      end

      selected = choices(key)
      found = available(key).select { |id| readable(key, id).downcase.includes?(query.downcase) }.sort_by { |id| readable(key, id).downcase }

      if key == Keys::Timezone
        return timezoneResults(query: query, found: found, selected: selected)
      end

      entries = found.map do |id|
        if selected.includes?(id)
          suffix = Default::SelectedSuffix

          if key == Keys::Language && selected.first? == id
            suffix = Default::DefaultLabel
          end
          readable(key, id).colorize(Paint::Green).to_s + suffix.colorize(Paint::Amber).to_s
        else
          readable(key, id)
        end
      end

      name = key.split(':').last
      label = Core::Display.safe(query).split('/').map(&.capitalize).join("/")
      View.title("#{name.colorize(Paint::Purple)}  /  #{label}   #{entries.size} #{Default::Matches}")
      puts
      half = (View.width - 8)//2
      rows = entries.size

      if entries.all? { |value| View.size(value) + 2 <= half }
        rows = (rows + 1)//2
      end
      rows.times do |index|
        puts ("    " + View.pad(entries[index], half) + entries[index + rows]?.to_s).rstrip
      end

      if first = found.first?
        puts
        View.field(label: Default::Choose, value: Default::EnableCommand % {name, readable(key: key, id: first)}, colour: Paint::Green)
      end
      puts
    rescue ismFailure
      ISM::Error.propagate(ismFailure)
    end

    private def timezoneResults(query, found, selected)
      width = View.width
      label = Core::Display.safe(text: query).split('/').map(&.capitalize).join("/")
      name = Keys::Timezone.lchop(Default::ComponentPrefix)
      count = "#{found.size} #{found.size == 1 ? Default::Match : Default::Matches}"
      heading = name.colorize(Paint::Purple).to_s + Default::ZoneTitle
      room = width - View::Default::ColumnGap - View.size(text: heading) - Default::ZoneCountGap.size - count.size
      parts = Core::Display.wrap(text: label, width: Math.max(1, room))

      if parts.size > 1
        label = parts.first.rchop + "…"
      end

      View.title(label: heading + label.colorize(Paint::White).to_s + Default::ZoneCountGap + count.colorize(Paint::Amber).to_s, colour: Paint::White)

      groups = found.group_by { |id| id.includes?('/') ? id.partition('/').first : Default::ZoneStandalone }

      groups.each do |region, ids|
        View.title(label: region, colour: Default::ZoneHeading)
        puts
        timezoneColumns(ids: ids, selected: selected, width: width)
      end

      if example = found.find { |id| !selected.includes?(id) }
        puts
        View.field(label: Default::ZoneExample, value: Default::ZoneCommand % example, colour: Paint::Green, span: Default::ZoneExampleWidth)
      end

      puts
    rescue ismFailure
      ISM::Error.propagate(ismFailure)
    end

    private def timezoneColumns(ids, selected, width)
      margin = View::Default::Margin
      room = width - margin.size
      gap = View::Default::ColumnGap
      entries = ids.map do |id|
        location = id.includes?('/') ? id.partition('/').last : id
        active = selected.includes?(id)
        colour = active ? Paint::Green : Paint::White
        suffix = active ? Default::SelectedSuffix : String.new
        text = location.colorize(colour).to_s

        if active
          text += suffix.colorize(Paint::Amber).to_s
        end

        {text, location, suffix, colour}
      end

      longest = entries.max_of { |entry| View.size(text: entry.first) }
      columns = (room // (longest + gap)).clamp(1, Default::ZoneColumns)
      span = (room - gap * (columns - 1)) // columns
      rows = (entries.size + columns - 1) // columns

      rows.times do |row|
        line = margin

        (row...entries.size).step(rows) do |index|
          text, location, suffix, colour = entries[index]

          if View.size(text: text) > room
            Core::Display.wrap(text: location, width: room).each do |part|
              puts margin + part.colorize(colour).to_s
            end

            unless suffix.empty?
              puts margin + suffix.strip.colorize(Paint::Amber).to_s
            end

            line = String.new
          else
            line += View.pad(text: text, width: span)
          end
        end

        unless line.empty?
          puts line.rstrip
        end
      end
    rescue ismFailure
      ISM::Error.propagate(ismFailure)
    end

    private def overview(keys, kind)
      components = kind == Default::ComponentKind
      span = Math.max(23, (keys.max_of? { |key| key.split(':').last.size } || 0) + 2)
      space = (View.width - 4 - span + 1)//2

      if components
        View.title("#{Default::Overview}   #{keys.size}")
        headers = Default::ComponentColumns
        puts "\n    #{headers[0].ljust(span)}#{headers[1].ljust(space)}#{headers[2]}\n\n"
      else
        View.title(Default::Features)
        puts "\n    #{kind.ljust(span)}#{Default::Providers}\n\n"
      end
      keys.each do |key|
        name = key.split(':').last.colorize(Paint::Purple).to_s

        unless components
          View.field(name, available(key).map { |id| readable(key, id) }.join(", "), Paint::Green, span)
          next
        end

        current = choices(key)
        selected = current.map_with_index { |id, index| formatted(key, id, Paint::Green, index == 0) }

        other = [] of String

        unless Keys::Supported.has_key?(key)
          other = (available(key) - current).map { |id| readable(key, id) }
        end

        if selected.empty?
          selected << Default::NoSelection.colorize(Paint::DarkGray).to_s
        end

        if selected.any? { |v| View.size(v) >= space } || other.any? { |v| View.size(v) > space }
          View.field(name, selected.join(", "), span: span)

          unless other.empty?
            View.field(Default::Choices, other.join(", "), span: span)
          end
          next
        end
        Math.max(selected.size, other.size).times do |index|
          puts ("    " + View.pad(name, span) + View.pad(selected[index]? || "", space) + (other[index]? || "")).rstrip
          name = ""
        end
      end
      puts

      if example = Default::Examples[kind]?
        View.field(label: Default::Details, value: example, colour: Paint::Green)
      end
      puts
    rescue ismFailure
      ISM::Error.propagate(ismFailure)
    end

    private def detail(key, kind)
      View.title(key.split(':').last, Paint::Purple)
      current = choices(key)

      if Keys::Supported.has_key?(key)
        puts

        if key == Keys::Language
          View.field(Default::DefaultChoice, current.first?.try { |id| readable(key, id) }, Paint::Green)
          View.field(Default::Additional, current.skip(1).map { |id| readable(key, id) }.join(", "), Paint::Green)
          View.field(Default::Encoding, Keys::UTF8, Paint::Amber)
        else
          View.field(Default::Selected, current.first?, Paint::Green)
        end
        puts
        return
      end
      View.lines(@definitions[key]["DESCRIPTION"].first, View.width - 4).each { |line| puts "    #{line}" }
      puts

      if kind == Default::ComponentKind
        if supportsDefault?(key: key)
          View.field(Default::DefaultChoice, current.first?.try { |id| readable(key, id) }, Paint::Green)
          View.field(Default::Additional, current.skip(1).map { |id| readable(key, id) }.join(", "), Paint::Green)
        else
          View.field(Default::Selected, current.map { |id| formatted(key, id, Paint::Green) }.join(", "))
        end

        View.field(Default::Choices, (available(key) - current).map { |id| readable(key, id) }.join(", "))
        puts

        if selectionMode(key).automatic?
          View.field(View::Default::Action, Default::AutomaticActions)
        else
          actions = acceptsDefault?(key: key) ? Default::DefaultActions : Default::MultiAction

          View.field(label: Default::ActionsLabel, value: actions, colour: Paint::Amber)
        end
      else
        label = Default::Providers

        available(key).each do |id|
          port, _, name = id.partition(':')
          View.field(label, "#{port.colorize(Paint::Red)}:#{name.colorize(Paint::Green)}")
          label = ""
        end
      end
      puts
    rescue ismFailure
      ISM::Error.propagate(ismFailure)
    end

    private def confirmation(key, id, action, changed, previous)
      View.title(key.split(':').last, Paint::Purple)
      puts
      current = choices(key)
      label = Default::Selected
      colour = Paint::Green
      span = View::Default::LabelWidth

      if changed && action == Default::Enable && selectionMode(key: key).single? && !previous.empty?
        View.field(Default::Previous, readable(key: key, id: previous.first), Paint::White)
      end

      case action
      when Default::Enable
        label = Default::Enabled

        unless changed
          label = Default::AlreadyOn
        end
      when Default::Disable
        colour = Paint::Red
        label = Default::Disabled

        unless changed
          label = Default::AlreadyOff
          span += 2
        end
      end

      text = formatted(key, id, colour)

      if action == Default::SetDefault
        label = Default::DefaultChoice

        if key == Keys::Language
          text += " (#{Keys::UTF8})".colorize(Paint::Amber).to_s
        end
      end

      View.field(label, text, span: span)

      unless changed
        View.field(View::Default::Status, Default::Unchanged, Paint::Green, span)
        puts
        return
      end

      others = current - [id]
      secondary = Default::Selected

      if action == Default::Enable
        secondary = Default::Also
      end

      if supportsDefault?(key: key)
        secondary = Default::Additional

        if action != Default::SetDefault && !current.empty? && current.first != id
          View.field(Default::DefaultChoice, readable(key, current.first), Paint::Green)
          others = others - [current.first]

          if action == Default::Enable
            secondary = Default::AlsoActive
          end
        end
      end

      unless others.empty?
        View.field(secondary, others.map { |entry| readable(key, entry) }.join(", "), Paint::Green)
      end
      planStatus(pending: !!Ism.planningRoot || !changes.empty?)
    rescue ismFailure
      ISM::Error.propagate(ismFailure)
    end

    private def suggestion(key)
      name = key.split(':').last

      if query = Default::Suggestions[name]?
        return Default::SearchCommand % {name, query}
      end

      if id = available(key).first?
        return Default::EnableCommand % {name, readable(key, id)}
      end
      Default::InspectSelection % name
    rescue ismFailure
      ISM::Error.propagate(ismFailure)
    end

    private def planStatus(pending, missing = [] of String, span = View::Default::LabelWidth, resolving = false)
      if resolving && pending && missing.empty?
        puts
        return
      end

      puts

      unless missing.empty?
        View.field(View::Default::Status, Default::Missing, Paint::Amber, span)
        missing.each { |key| View.field(label: View::Default::Action, value: suggestion(key: key), colour: Paint::Green, span: span) }
      else
        if pending
          View.field(label: View::Default::Status, value: Default::Pending, colour: Paint::Amber, span: span)
          puts View::Default::Margin + View.hint(text: Default::Instruction.strip)
        else
          View.field(View::Default::Status, Default::Current, Paint::Green, span)
        end
      end
      puts
    rescue ismFailure
      ISM::Error.propagate(ismFailure)
    end

    def componentActions(subject)
      requested = Default::ComponentPrefix + subject
      key = @definitions.keys.find { |entry| entry.downcase == requested.downcase }
      actions = [Default::Show]

      if !key || hidden?(key: key)
        return nil
      end

      if Keys::Supported.has_key?(key)
        actions << Default::Search
      end

      unless selectionMode(key: key).automatic?
        actions << Default::Enable << Default::Disable

        if acceptsDefault?(key: key)
          actions << Default::SetDefault
        end
      end

      actions
    rescue ismFailure
      ISM::Error.propagate(ismFailure)
    end

    def display(kind, query = nil, action = nil, provider = nil)
      if @definitions.empty?
        raise ArgumentError.new(Default::NoPorts)
      end

      keys = @definitions.keys.select { |key| !hidden?(key: key) && key.starts_with?("#{kind}:") && (!query || key.downcase == "#{kind}:#{query}".downcase) }.sort

      unless query
        return overview(keys, kind)
      end

      key = keys.first? || raise ArgumentError.new(Default::Unknown % {kind, query})

      if action && provider
        if action == Default::Search
          return searchValues(key, provider)
        end

        requests = pendingDefaults

        if action == Default::Disable && (pending = requests[key]?)
          matches = (pending.first - pending.last).select do |value|
            {value.downcase, value.split(':').last.downcase}.includes?(provider.downcase)
          end

          if matches.size == 1 && choices(key: key).none? { |id| id.split(':').last.downcase == provider.downcase }
            if choices(key: key).empty? && !File.info?(path(key: key), follow_symlinks: false)
              Managed.atomic(path: path(key: key), content: String.new)
            end

            cancelDefaults(key: key, requests: requests)
            View.title(label: key.lchop(Default::ComponentPrefix), colour: Paint::Purple)
            puts
            View.field(label: Default::Cancelled, value: matches.first, colour: Paint::Red)
            puts
            return
          end
        end

        value = userChoice(key: key, query: provider)
        id = find(key, value)
        previous = choices(key: key)
        changed = change(key: key, action: action, query: id)

        if changed || action != Default::Disable
          cancelDefaults(key: key, requests: requests)
        end

        confirmation(key: key, id: id, action: action, changed: changed, previous: previous)
      else
        detail(key, kind)
      end
    rescue ismFailure
      ISM::Error.propagate(ismFailure)
    end
  end
end
