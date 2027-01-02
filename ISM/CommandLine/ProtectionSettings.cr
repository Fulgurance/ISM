class ISM::CommandLine

    private def scopedName
        if SecurityAction::Host.new.matches(argument: ARGV[1])
            return Labels::Host
        end

        if SecurityAction::Target.new.matches(argument: ARGV[1])
            return Labels::Target
        end

        raise ArgumentError.new(Labels::Scope)
    rescue failure
        ISM::Error.propagate(failure)
    end

    private def changeProtection(settings, action)
        rules = Resolver.parse(data: settings.fallbackRules)

        if action == Labels::ResetFallback
            rules.global = Labels::Equivalent
            rules.overrides.clear

            if rules.preference(name: Labels::Source) == Labels::PlainSource
                rules.preferred.delete(Labels::Source)
            end

            if [Labels::Copy, Labels::FsFiles, Labels::Fuse].includes?(rules.preference(name: Labels::Integrity))
                rules.preferred.delete(Labels::Integrity)
            end
        elsif action == Labels::SetFallback && ARGV.size == 4
            rules.change(name: "", action: action, value: ARGV.last)
        else
            index = policyIndex(name: ARGV[2])
            name = Labels::Names[index]

            if index < 3
                raise ArgumentError.new(Labels::Foundation)
            end

            case action
            when Labels::Reset
                if name == Labels::Integrity
                    rules.changeFormat(action: Labels::SetFormat, value: Labels::Auto)
                    rules.changeAttachment(action: Labels::SetAttachment, value: Labels::Auto)
                end

                rules.overrides.delete(name)
                rules.preferred.delete(name)
                rules.alternatives.delete(name)
                editPolicy(settings: settings, index: index, value: Rules.values(settings: Settings.new)[index])
            when Labels::SetState
                editPolicy(settings: settings, index: index, value: ARGV.last)
            else
                rules.change(name: name, action: action, value: ARGV.last)
            end
        end

        settings.fallbackRules = rules.encode
    rescue failure
        ISM::Error.propagate(failure)
    end

    private def ruleRows(settings)
        rules = Resolver.parse(data: settings.fallbackRules)
        rows = {Labels::Fallback => rules.global}

        unless rules.automaticFormat
            rows[Labels::Format] = rules.formats.join(" → ")
        end

        unless rules.automaticAttachment
            rows[Labels::Attachment] = rules.attachments.join(" → ")
        end

        Labels::Names.each do |name|
            if mode = rules.overrides[name]?
                rows["#{name} / #{Labels::Fallback}"] = mode
            elsif rules.fallback(name: name) != rules.global
                rows["#{name} / #{Labels::Fallback}"] = rules.fallback(name: name)
            end

            if method = rules.preferred[name]?
                rows["#{name} / #{Labels::Preferred}"] = method
            end

            if methods = rules.alternatives[name]?
                rows["#{name} / #{Labels::Alternatives}"] = methods.join(", ")
            end
        end

        rows
    rescue failure
        ISM::Error.propagate(failure)
    end

    private def showPreferences(settings)
        ruleRows(settings: settings).each do |key, value|
            label = protectionLabel(key: key, separate: true)

            policyRow(label: label, value: value)
        end
    rescue failure
        ISM::Error.propagate(failure)
    end

    private def protectionLabel(*, key : String, separate : Bool = false)
        name, separator, label = key.partition(" / ")

        if separator.empty?
            return key
        end

        index = policyIndex(name: name)

        if separate
            puts
        end

        policyRow(label: Labels::ProtectionTitle, value: Labels::Labels[index], colour: PaintPolicy::Purple)
        label
    rescue failure
        ISM::Error.propagate(failure)
    end

    private def ruleColour(*, label : String, value : String)
        fallback = label.in?(Labels::Preferred, Labels::Alternatives) ? PaintPolicy::Implementation : PaintPolicy::Green

        Core::Colour.value(label: label, text: value, fallback: fallback)
    rescue failure
        ISM::Error.propagate(failure)
    end

    private def showRuleChanges(before, after)
        previous = ruleRows(settings: before)
        requested = ruleRows(settings: after)

        (previous.keys | requested.keys).each do |key|
            if previous[key]? == requested[key]?
                next
            end

            from = previous[key]? || Labels::NoProfile
            to = requested[key]? || Labels::NoProfile

            if key == Labels::Attachment || key == Labels::Format || key.ends_with?("/ #{Labels::Preferred}")
                from = previous[key]? || Labels::Auto
                to = requested[key]? || Labels::Auto
            end

            if key.ends_with?("/ #{Labels::Fallback}")
                from = previous[key]? || previous[Labels::Fallback] + Labels::Inherited
                to = requested[key]? || requested[Labels::Fallback] + Labels::Inherited
            end

            label = protectionLabel(key: key)
            widths = Core::Display.widths(24, 23, 23)
            current = ruleColour(label: label, value: from)
            proposed = ruleColour(label: label, value: to)

            puts
            Core::Display.row(widths: widths, values: Labels::ChangeTitles, colours: {PaintPolicy::White, PaintPolicy::White, PaintPolicy::White})
            Core::Display.row(widths: widths, values: {label, from, to}, colours: {PaintPolicy::White, current, proposed})

            if key == Labels::Format
                puts
                Core::Interface.paragraph(text: Labels::FormatInfo)
            elsif (key == Labels::Fallback || key.starts_with?(Labels::Integrity)) &&
                  (to.starts_with?(Labels::ReducedMode) || to.includes?(Labels::Copy) || to.includes?(Labels::FsFiles) || to.includes?(Labels::Fuse))
                puts
                Core::Interface.paragraph(text: Labels::FuseNote)
                Core::Interface.paragraph(text: Labels::ReducedFiles)
                Core::Interface.paragraph(text: Labels::ReducedCopy)
            end
        end
    rescue failure
        ISM::Error.propagate(failure)
    end

    private def implementationStatus(settings, name, state)
        rules = Resolver.parse(data: settings.fallbackRules)
        result = Resolver.candidate(name: name, state: state, rules: rules) do |method|
            Resolver.unavailable(method: method, settings: settings)
        end

        if result.is_a?(Resolver::Decision)
            return "#{result.selected.name.colorize(PaintPolicy::Implementation)}  #{Labels::Preflight}"
        end

        Labels::Unavailable
    rescue failure
        ISM::Error.propagate(failure)
    end

    private def protectionSupport(scope, index)
        settings = policySettings(scope: scope)
        rules = Resolver.parse(data: settings.fallbackRules)
        name = Labels::Names[index]
        host = scope == Labels::Host

        Core::Display.heading(text: "#{Labels::Labels[index]} / #{scope.capitalize}")
        policyRow(label: Labels::Identifier, value: name, colour: PaintPolicy::Purple)
        policyRow(label: Labels::ConfigurationKey, value: Rules.values(settings: settings)[index])

        unless host
            active = policySettings(scope: scope, current: true)

            if active.toData != settings.toData
                puts Labels::PendingTitle.colorize(PaintPolicy::Amber)
            end
        end

        if index >= 3
            effective = rules.fallback(name: name)
            inherited = !rules.overrides.has_key?(name) && effective == rules.global

            policyRow(label: Labels::Fallback, value: inherited ? effective + Labels::Inherited : effective)
        end

        if methods = Labels::Methods[name]?
            policyRow(label: Labels::Preferred, value: rules.preference(name: name))
            policyRow(label: Labels::Alternatives, value: rules.alternatives[name]?.try(&.join(", ")) || Labels::NoProfile)

            if name == Labels::ElfInspection
                policyRow(label: Labels::CacheReader, value: Labels::NativeCache)
                policyRow(label: Labels::InspectorSlots, value: Labels::InspectorLimit)
            end

            if name == Labels::Integrity
                policyRow(label: Labels::Format, value: rules.formats.join(" → "))
                policyRow(label: Labels::PreferredFormat, value: rules.automaticFormat ? Labels::Auto : rules.formats.first)
                rules.formats.each do |format|
                    note = if !rules.imageFormats.includes?(format)
                               Labels::FormatExcluded
                           elsif host
                               Integrity.builderMissing(format: format) || Labels::FormatCheck
                           else
                               Labels::Unverified
                           end

                    policyRow(label: format, value: note, colour: note == Labels::FormatCheck ? PaintPolicy::White : PaintPolicy::Amber)
                end

                policyRow(label: Labels::Attachment, value: rules.attachments.join(" → "))

                if rules.automaticAttachment
                    policyRow(label: Labels::PreferredAttachment, value: Labels::Auto)
                else
                    policyRow(label: Labels::PreferredAttachment, value: rules.attachments.first)
                end
            end

            state = Rules.values(settings: settings)[index]

            if host && state != Labels::Off
                policyRow(label: Labels::Activation, value: implementationStatus(settings: settings, name: name, state: state))
            end

            Core::Display.heading(text: Labels::MethodsTitle)

            methods.each do |method|
                reason = host ? Resolver.unavailable(method: method, settings: settings) : Labels::Unverified
                status = reason || (method == Labels::PlainSource ? Mirror::Default::Reduced : nil) || (method == Labels::Fuse ? Labels::FuseNote : nil) || (method == Labels::FsFiles ? Labels::ReducedFiles : (method == Labels::Copy ? Labels::ReducedCopy : Labels::Probe))

                policyRow(label: method.colorize(PaintPolicy::Implementation).to_s, value: status, colour: reason ? PaintPolicy::Amber : PaintPolicy::White)
            end
        elsif [Labels::Preverification, Labels::KernelCheck].includes?(name) && settings.dependencyIntegrity == Labels::Off
            policyRow(label: Labels::Activation, value: Labels::Skipped)
        else
            policyRow(label: Labels::Activation, value: host ? Labels::Probe : Labels::Unverified)
        end

        puts

        if name == Labels::Integrity
            Core::Interface.paragraph(text: Labels::FormatInfo)
        end

        Core::Interface.paragraph(text: Labels::Descriptions[index])
    rescue failure
        ISM::Error.propagate(failure)
    end
end
