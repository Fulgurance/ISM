module ISM::Component
  class Registry
    class RequiredChoice < Software::ComponentCondition::Failure
      getter action : String
      getter title : String

      def initialize(reason : String, @action : String, @title : String)
        super(reason)
      end
    end

    alias View = Core::Interface
    alias Paint = Core::Colour::Default
    alias Keys = Managed::Default

    module Default
      Search             = "search"
      Unknown            = "Unknown %s %s"
      UnknownValue       = "Unknown selection %s. Use ism component %s search with a keyword."
      Unsupported        = "Search is available for Language and Timezone."
      EmptyQuery         = "Enter a search term."
      Languages          = {"pt" => "Portuguese"}
      Regions            = {"United Kingdom" => "UK", "United States" => "US", "Hong Kong SAR China" => "Hong Kong"}
      WordBreak          = /[^\p{L}\p{N}]+/
      SelectAction       = "select (-sel)"
      MultiAction        = "activate (-a)   deactivate (-d)"
      Overview           = "System components"
      Features           = "Implementations"
      ComponentColumns   = {"Component", "Selected", "Other providers"}
      Providers          = "Providers"
      Details            = "Show details"
      Examples           = {"Component" => "ism component FileSystem show", "Implementation" => "ism implementation Argp show"}
      DefaultChoice      = "Default"
      Additional         = "Additional"
      Encoding           = "Encoding"
      Selected           = "Selected"
      Choices            = "Other choices"
      ActionsLabel       = "Actions"
      Unchanged          = "No changes needed"
      AlreadyOff         = "Already inactive"
      AlreadyOn          = "Already active"
      Activated          = "Activated"
      Deactivated        = "Deactivated"
      Also               = "Also selected"
      AlsoActive         = "Also active"
      Matches            = "matches"
      SelectedSuffix     = " (selected)"
      Choose             = "Select"
      SelectCommand      = "ism component %s select %s"
      SearchCommand      = "ism component %s search %s"
      ChoiceRequired     = "%s selection required"
      MissingReason      = "Choose a value for %s before resolving the plan."
      ArchitectureReason = "Choose a processor architecture before resolving the plan."
      Suggestions        = {"Language" => "english", "Timezone" => "europe"}
      NoSelection        = "Not selected"
    end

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
      elsif qualifier && key == Keys::Language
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
        View.field(Default::Choose, Default::SelectCommand % {name, readable(key, first)})
      end
      puts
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
        View.field(Default::Details, example)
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
        View.field(Default::Selected, current.map { |id| formatted(key, id, Paint::Green) }.join(", "))
        View.field(Default::Choices, (available(key) - current).map { |id| readable(key, id) }.join(", "))
        puts

        case selectionMode(key)
        when .multiple?
          View.field(Default::ActionsLabel, Default::MultiAction, Paint::Amber)
        when .automatic?
          View.field(View::Default::Action, Default::AutomaticActions)
        else
          View.field(View::Default::Action, Default::SelectAction, Paint::Amber)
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

    private def confirmation(key, id, action, changed)
      View.title(key.split(':').last, Paint::Purple)
      puts
      current = choices(key)
      label = Default::Selected
      colour = Paint::Green
      span = View::Default::LabelWidth

      case action
      when Default::Activate
        label = Default::Activated

        unless changed
          label = Default::AlreadyOn
        end
      when Default::Deactivate
        colour = Paint::Red
        label = Default::Deactivated

        unless changed
          label = Default::AlreadyOff
          span += 2
        end
      end
      text = formatted(key, id, colour)

      if key == Keys::Language && action == Default::Select
        label = Default::DefaultChoice
        text += " (#{Keys::UTF8})".colorize(Paint::Amber).to_s
      end
      View.field(label, text, span: span)

      unless changed
        View.field(View::Default::Status, Default::Unchanged, Paint::Green, span)
        puts
        return
      end
      others = current - [id]
      secondary = Default::Selected

      if action == Default::Activate
        secondary = Default::Also
      end

      if key == Keys::Language
        secondary = Default::Additional

        if action != Default::Select && !current.empty?
          View.field(Default::DefaultChoice, readable(key, current.first), Paint::Green)
          others = others - [current.first]

          if action == Default::Activate
            secondary = Default::AlsoActive
          end
        end
      end

      unless others.empty?
        View.field(secondary, others.map { |entry| readable(key, entry) }.join(", "), Paint::Green)
      end
      planStatus(!changes.empty?)
    rescue ismFailure
      ISM::Error.propagate(ismFailure)
    end

    private def suggestion(key)
      name = key.split(':').last

      if query = Default::Suggestions[name]?
        return Default::SearchCommand % {name, query}
      end

      if id = available(key).first?
        command = Default::SelectCommand

        if selectionMode(key).multiple?
          command = Default::AddSelection
        end
        return command % {name, readable(key, id)}
      end
      Default::InspectSelection % name
    rescue ismFailure
      ISM::Error.propagate(ismFailure)
    end

    private def planStatus(pending, missing = [] of String)
      puts

      unless missing.empty?
        View.field(View::Default::Status, Default::Missing, Paint::Amber)
        missing.each { |key| View.field(View::Default::Action, suggestion(key)) }
      else
        if pending
          View.field(View::Default::Status, Default::Pending, Paint::Amber)
          puts View::Default::Margin + Default::Instruction.strip
        else
          View.field(View::Default::Status, Default::Current, Paint::Green)
        end
      end
      puts
    rescue ismFailure
      ISM::Error.propagate(ismFailure)
    end

    def display(kind, query = nil, action = nil, provider = nil)
      keys = @definitions.keys.select { |key| key.starts_with?("#{kind}:") && (!query || key.downcase == "#{kind}:#{query}".downcase) }.sort

      unless query
        return overview(keys, kind)
      end
      key = keys.first? || raise ArgumentError.new(Default::Unknown % {kind, query})

      if action && provider
        if action == Default::Search
          return searchValues(key, provider)
        end
        value = userChoice(key, provider)
        id = find(key, value)
        changed = change(key, action, id)
        confirmation(key, id, action, changed)
      else
        detail(key, kind)
      end
    rescue ismFailure
      ISM::Error.propagate(ismFailure)
    end
  end
end
