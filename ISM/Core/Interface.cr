module ISM::Core::Interface
  alias Paint = Colour::Default

  module Default
    Escape         = /\e\[[0-9;]*m/
    Margin         = "    "
    LabelWidth     = 16
    None           = "None"
    Status         = "Status"
    Action         = "Action"
    Log            = "Log"
    Conflict       = "File ownership conflict"
    ConflictFields = {"File", "Owner", "Requested by"}
    Unmanaged      = "Unmanaged file"
    ColumnGap      = 2
    Menu           = {"Shortcut", "Action", "Purpose"}
    Examples       = "Examples"
    ProblemHeading = "Component condition"
    ErrorPrefix    = "Error: "
    TaskStopped    = "The generated task stopped unexpectedly."
    CompileTitle   = "Task compilation failed"
    CompileFailure = "Cannot compile %s."
    More           = "..."
    MaximumDetails =   6
    DetailLength   = 280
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
    prefix = Default::Margin + pad(label, span)

    if size(content) <= available
      puts prefix + content.colorize(colour).to_s
      return
    end
    lines(content, available).each_with_index do |line, index|
      if index > 0
        prefix = " " * (Default::Margin.size + span)
      end
      puts prefix + line.colorize(colour).to_s
    end
  rescue ismFailure
    ISM::Error.propagate(ismFailure)
  end

  def self.menu(name, description, options, examples)
    title(name)
    puts "\n    #{description}\n\n"
    headings = Default::Menu
    puts "    #{headings[0].ljust(12)}#{headings[1].ljust(15)}#{headings[2]}\n\n"

    options.each do |option|
      command = option.shortText.ljust(12).colorize(Paint::Amber).to_s + option.longText.colorize(Paint::Green).to_s
      field(command, option.description.rstrip('.'), span: 27)
    end
    title(Default::Examples)
    puts
    examples.each { |example| puts "    #{example}" }
    puts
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
