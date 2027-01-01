module ISM::Core::Notification
  alias Panel = ISM::Core::Interface
  alias Ink = ISM::Core::Colour::Default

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

    capacity = Parallelism.sample
    settings = Ism.jobSettings

    software.each_with_index do |item, index|
      planRow(item, statuses[index], temporary, width, marker)

      if item.declarative?
        next
      end

      choices = Software::BuildRequirements.linkers(software: item)

      choices.group_by { |_, driver| driver }.each do |driver, entries|
        label = Software::BuildRequirements::Default::PlanLabel

        if choices.values.uniq.size > 1 || choices.size != Software::LocalTools::Default::Phases.size
          label += " (#{entries.map(&.[0]).join(Software::BuildRequirements::Default::Separator)})"
        end

        puts Default::OptionIndent + label.colorize(Ink::Purple).to_s + "  " + driver.colorize(Ink::Green).to_s
      end

      counts = Software::LocalTools::Default::Phases.map do |phase|
        rules = Software::BuildRequirements.active(software: item, phase: phase)
        count, reason, warning = Parallelism.calculate(settings: settings, rules: rules, capacity: capacity)

        {phase, count.to_s, warning, reason}
      end

      requested = settings.buildJobs(forTarget: false)

      if counts.any? { |entry| entry[1] != requested || entry[2] || !entry[3].empty? }
        groups = counts.group_by { |entry| {entry[1], entry[2], entry[3]} }

        groups.each do |key, entries|
          label = groups.size == 1 ? Parallelism::Default::Plan : entries.map(&.[0]).join(", ")
          colour = Colour.value(label: "", text: requested, fallback: Ink::Count)
          detail = "#{label}  #{requested.colorize(colour)} → #{key[0].colorize(Ink::Count)}"

          puts Default::OptionIndent + detail

          unless key[2].empty?
            puts Default::OptionIndent + key[2]
          end

          if key[1]
            puts Default::OptionIndent + Parallelism::Default::Warning
          end
        end
      end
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
    Panel.field(label: Default::TotalLabel, value: "#{statuses.size.to_s.colorize(Ink::Count)} #{noun}")
    puts
    printQuestion(question: question, highlight: true)
  rescue ismFailure
    ISM::Error.propagate(ismFailure)
  end
end
