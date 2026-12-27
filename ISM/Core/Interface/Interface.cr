module ISM::Core::Interface

  alias Paint = Colour::Default

  # Keep the surrounding explanation in its original colour.
  def self.hint(text : String, colour = nil)
    match = Default::CommandHint.match(text)

    unless match
      return colour ? text.colorize(colour).to_s : text
    end

    prefix = match.pre_match
    suffix = match.post_match
    command = match[0].colorize(Paint::Green).to_s

    if colour
      return prefix.colorize(colour).to_s + command + suffix.colorize(colour).to_s
    end

    prefix + command + suffix
  rescue failure
    ISM::Error.propagate(failure)
  end

  def self.summary(reason, fallback)
    details = [] of String

    reason.each_line do |line|
      text = line.strip.gsub(/[[:cntrl:]]/, " ")

      if text.empty? || details.includes?(text)
        next
      end

      if details.size == Default::MaximumDetails
        details << Default::More
        break
      end

      if text.size > Default::DetailLength
        text = text[0, Default::DetailLength - Default::More.size] + Default::More
      end
      details << text
    end

    if details.empty?
      return fallback
    end
    details.join("\n    ")
  rescue ismFailure
    ISM::Error.propagate(ismFailure)
  end

  def self.width
    Terminal.terminalSize.first.clamp(32, 180)
  rescue ismFailure
    ISM::Error.propagate(ismFailure)
  end

  def self.size(text)
    Terminal.displayWidth(text.gsub(Default::Escape, ""))
  rescue ismFailure
    ISM::Error.propagate(ismFailure)
  end

  def self.pad(text, width)
    text + " " * Math.max(0, width - size(text))
  rescue ismFailure
    ISM::Error.propagate(ismFailure)
  end

  def self.title(label, colour = Paint::Green)
    puts "\n  #{label.colorize(colour)}"
  rescue ismFailure
    ISM::Error.propagate(ismFailure)
  end

  def self.lines(text, space)
    rows = [] of String
    line = ""

    text.split.each do |word|
      if !line.empty? && size(line) + size(word) + 1 > space
        rows << line
        line = ""
      end

      unless line.empty?
        line += " "
      end

      line += word
    end

    unless line.empty?
      rows << line
    end
    rows
  rescue ismFailure
    ISM::Error.propagate(ismFailure)
  end

  def self.field(label, value, colour = Paint::White, span = Default::LabelWidth)
    span = Math.max(span, size(label) + Default::ColumnGap)
    content = value.to_s

    if content.empty?
      content = Default::None
      colour = Paint::DarkGray
    end

    available = width - span - Default::Margin.size

    if available < Default::ColumnGap
      puts Default::Margin + label
      paragraph(text: content)
      return
    end

    prefix = Default::Margin + pad(label, span)

    if size(content) <= available
      puts prefix + content.colorize(colour).to_s
      return
    end
    lines(content, available).each_with_index do |line, index|
      if index > 0
        prefix = " " * (Default::Margin.size + span)
      end
      Display.wrap(text: line, width: Math.max(available, 1)).each do |part|
        puts prefix + part.colorize(colour).to_s
        prefix = " " * (Default::Margin.size + span)
      end
    end
  rescue ismFailure
    ISM::Error.propagate(ismFailure)
  end

  def self.menu(name, description, options, examples)
    Display.heading(text: name)
    gap = Default::ShortcutWidth
    action = Math.max(Default::ActionWidth, options.max_of(&.longText.size) + Default::ColumnGap)
    headings = Default::Menu
    span = gap + action

    if width < span + Default::LabelWidth
      options.each do |option|
        puts Default::Margin + option.shortText.colorize(Paint::Amber).to_s + " " + option.longText.colorize(Paint::Green).to_s
        paragraph(text: option.description)
      end

      return
    end

    puts Default::Margin + headings[0].ljust(gap) + headings[1].ljust(action) + headings[2]
    puts

    options.each do |option|
      command = option.shortText.ljust(gap).colorize(Paint::Amber).to_s + option.longText.colorize(Paint::Green).to_s
      field(label: command, value: option.description.rstrip('.'), span: span)
    end

    puts
  rescue ismFailure
    ISM::Error.propagate(ismFailure)
  end

  def self.paragraph(*, text : String)
    available = width - Default::Margin.size

    lines(text: Display.safe(text: text), space: available).each do |line|
      Display.wrap(text: line, width: available).each do |part|
        puts Default::Margin + part
      end
    end
  rescue ismFailure
    ISM::Error.propagate(ismFailure)
  end

  def self.portResult(*, name, port, status)
    Display.heading(text: Default::Port)
    Display.field(label: Default::Name, value: name, colour: Paint::PortName)

    if port
      source = Default::Remote

      if port.local?
        source = Default::Local
      end

      field(label: Default::Source, value: source)
      paragraph(text: port.url)
    end

    colour = Paint::DarkGray

    if status == Default::Open
      colour = Paint::Green
    end

    field(label: Default::Status, value: status, colour: colour)
    puts
  rescue ismFailure
    ISM::Error.propagate(ismFailure)
  end

  def self.softwareLabel(*, software)
    if software.version.empty?
      return software.fullName
    end

    software.fullVersionName
  rescue ismFailure
    ISM::Error.propagate(ismFailure)
  end

  def self.result(*, title, label, value, status, negative = false, software = nil)
    Display.heading(text: title)

    if software
      Display.field(label: Default::Software, value: software, colour: Paint::Green)
    end

    Display.field(label: label, value: value, colour: Paint::Purple)
    colour = Paint::Green

    if negative
      colour = Paint::SoftRed
    end

    Display.field(label: Default::Status, value: status, colour: colour)
    puts
  rescue ismFailure
    ISM::Error.propagate(ismFailure)
  end

  def self.setting(*, label, previous, current, forTarget : Bool, pathValue = false)
    heading = Default::HostSettings

    if forTarget
      heading = Default::TargetSettings
    end

    Display.heading(text: heading)

    before = settingText(value: previous)
    after = settingText(value: current)
    oldColour = pathValue ? Paint::Purple : Paint::DarkGray
    newColour = pathValue ? Paint::Purple : Paint::Green

    if previous == current
      field(label: label, value: after, colour: newColour)
      paragraph(text: Default::Same)
    elsif size(text: before) + size(text: after) + Default::ChangeWidth + Default::Margin.size + Default::Arrow.size > width
      field(label: label, value: before, colour: oldColour)
      field(label: Default::Changed, value: after, colour: newColour)
    else
      colour = newColour

      if current == false
        colour = Paint::SoftRed
      end

      arrow = Default::Fallback

      if Terminal.supportsUnicode
        arrow = Default::Arrow
      end

      puts Default::Margin + label.ljust(Default::ChangeWidth) + before.colorize(oldColour).to_s + arrow + after.colorize(colour).to_s
    end

    puts
  rescue ismFailure
    ISM::Error.propagate(ismFailure)
  end

  def self.settingText(*, value)
    case value
    when true
      Default::On
    when false
      Default::Off
    else
      Display.safe(text: value.to_s).presence || Default::Empty
    end
  rescue ismFailure
    ISM::Error.propagate(ismFailure)
  end

  def self.problem(title, message, action, log = nil)
    puts "\n#{Notification.errorHeading(Display.safe(title), installation: true)}\n\n"
    lines(Display.safe(message), width - 4).each { |line| puts "    #{line}" }
    puts
    field(Default::Action, Display.safe(action), Paint::Green)

    if log
      puts
      field(Default::Log, log, Paint::Green)
    end
    puts
  rescue ismFailure
    ISM::Error.propagate(ismFailure)
  end

  def self.conflict(path, owner, requester)
    parts = [Default::Conflict]

    {path, owner, requester}.each_with_index do |value, index|
      parts << Default::ConflictFields[index].ljust(Default::LabelWidth) + value.gsub(/[[:cntrl:]]/, " ")
    end
    parts.join("\n")
  rescue ismFailure
    ISM::Error.propagate(ismFailure)
  end

  def self.conflictReport(reason, log = nil)
    fields = reason.lines

    unless fields.size == 4 && fields.first == Default::Conflict
      return ""
    end
    Default::ConflictFields.each_with_index do |name, index|
      unless fields[index + 1].starts_with?(name.ljust(Default::LabelWidth))
        return ""
      end
    end

    String.build do |output|
      output << "\n" << Notification.errorHeading(Default::Conflict, installation: true) << "\n\n"
      Default::ConflictFields.each_with_index do |label, index|
        value = fields[index + 1].lchop(label.ljust(Default::LabelWidth)).gsub(/[[:cntrl:]]/, " ")
        colour = {Paint::White, Paint::Purple, Paint::SoftRed}[index]
        output << Default::Margin << label.ljust(Default::LabelWidth) << value.colorize(colour) << '\n'
      end

      if log
        output << "\n    " << Default::Log.ljust(Default::LabelWidth) << log.colorize(Paint::Green) << '\n'
      end
    end
  rescue ismFailure
    ISM::Error.propagate(ismFailure)
  end
end
