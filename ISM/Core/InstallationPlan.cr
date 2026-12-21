module ISM::Core::Notification
  alias Panel = ISM::Core::Interface
  alias Ink = ISM::Core::Colour::Default

  module Default
    PlanHeading    = "Installation plan"
    SummaryHeading = "Installation summary"
    RequestedLabel = "Requested"
    ComponentLabel = "Component"
    TotalLabel     = "Total"
    OneStep        = "installation step"
    Steps          = "installation steps"
    StatusGroups   = {"Install" => {:new, :additionalVersion}, "Build passes" => {:buildingPhase}, "Rebuild" => {:rebuild, :codependency, :optionUpdate}, "Update" => {:update}, "Downgrade" => {:downgrade}}
    BuildMarker    = "●"
    SimpleMarker   = "*"
    RebuildColour  = ISM::Core::Colour.selectColour(Colorize::ColorRGB.new(66, 210, 197), 80_u8, :cyan)
    OptionIndent   = "      "
    OptionOpen     = "{ "
    OptionClose    = " }"
    Positive       = "+"
    Negative       = "-"
    CleanupHeading = "System cleanup"
  end

  private def self.buildMarker
    if Terminal.supportsAnimation && Terminal.supportsUnicode && !Terminal.isLinuxConsole && Terminal.displayWidth(Default::BuildMarker) == 1
      return Default::BuildMarker
    end
    Default::SimpleMarker
  rescue ismFailure
    ISM::Error.propagate(ismFailure)
  end

  private def self.optionsBlock(items)
    Default::OptionOpen.colorize(Ink::DarkGray).to_s + items.join(" ") + Default::OptionClose.colorize(Ink::DarkGray).to_s
  rescue ismFailure
    ISM::Error.propagate(ismFailure)
  end

  private def self.planRow(software, status, temporary, width, marker)
    heading = "  " + software.colouredFullVersionName
    labels = Ism.registry.labels(software)

    unless labels.empty?
      heading += " (#{labels.join(", ")})".colorize(Ink::Purple).to_s
    end

    if temporary && Ism.softwareIsRequestedSoftware(software) && !software.passEnabled
      heading += Default::TemporaryLabel.colorize(Ink::Amber).to_s
    end
    tint = Ink::Amber

    case status
    when :new
      tint = Ink::Green
    when :codependency, :rebuild, :optionUpdate
      tint = Default::RebuildColour
    when :downgrade
      tint = Ink::SoftRed
    end
    reason = installationSoftwareStatusText(software, status) + " " + marker.colorize(tint).to_s
    col = width - Panel.size(reason)
    options = software.options.reject(&.isPass).map do |option|
      if option.active
        (Default::Positive + option.name).colorize(Ink::Green).to_s
      else
        (Default::Negative + option.name).colorize(Ink::DarkGray).to_s
      end
    end

    unless options.empty?
      block = optionsBlock(options)

      if Panel.size(heading) + Panel.size(block) + 2 <= col
        heading += " " + block
        options.clear
      end
    end

    if Panel.size(heading) >= col
      puts heading
      heading = ""
    end
    puts Panel.pad(heading, col) + reason
    group = [] of String
    used = Default::OptionIndent.size + Default::OptionOpen.size + Default::OptionClose.size
    limit = width - used

    options.each do |option|
      cells = Panel.size(option)

      if !group.empty? && cells > limit
        puts Default::OptionIndent + optionsBlock(group)
        group.clear
        limit = width - used
      end
      group << option
      limit -= cells + 1
    end

    unless group.empty?
      puts Default::OptionIndent + optionsBlock(group)
    end
  rescue ismFailure
    ISM::Error.propagate(ismFailure)
  end

  private def self.planList(software, statuses, temporary)
    width = Panel.width - 2
    marker = buildMarker
    Panel.title(Default::PlanHeading)
    puts

    software.each_with_index do |item, index|
      planRow(item, statuses[index], temporary, width, marker)
    end
  rescue ismFailure
    ISM::Error.propagate(ismFailure)
  end

  def self.planQuestion(statuses, question, structural = false)
    Panel.title(Default::SummaryHeading)
    puts

    unless structural
      label = Default::RequestedLabel
      Ism.requestedSoftwares.each do |item|
        Panel.field(label, item.colouredFullVersionName)
        label = ""
        roles = Ism.registry.labels(item)

        unless roles.empty?
          Panel.field(Default::ComponentLabel, roles.join(", "), Ink::Purple)
        end
      end
      puts
    end
    counts = statuses.tally
    Default::StatusGroups.each do |label, group|
      count = group.sum { |status| counts.fetch(status, 0) }

      if count > 0
        colour = Ink::Amber

        if group.includes?(:new)
          colour = Ink::Green
        end
        Panel.field(label, count, colour)
      end
    end
    noun = Default::Steps

    if statuses.size == 1
      noun = Default::OneStep
    end
    puts
    Panel.field(Default::TotalLabel, "#{statuses.size} #{noun}")
    puts
    printQuestion(question: question, highlight: true)
  rescue ismFailure
    ISM::Error.propagate(ismFailure)
  end
end
