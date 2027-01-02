class ISM::CommandLine

    alias Resolver = Core::Security::Resolution
    alias Rules = Core::Security::Policy
    alias Labels = Core::Security::Policy::Default
    alias SecurityAction = ISM::Option::Security
    alias PaintPolicy = Core::Colour::Default

    private def policyIndex(name)
        Labels::Names.index { |key| key.downcase == name.downcase } || raise ArgumentError.new(Labels::Unknown)
    rescue failure
        ISM::Error.propagate(failure)
    end

    private def policySettings(scope, current = false)
        case scope.downcase
        when Labels::Host
            @hostSettings
        when Labels::Target
            target = TargetRegistry.root

            if target == "/"
                raise ArgumentError.new(Settings::Default::ErrorTargetPathNotSetText)
            end

            if fields = pendingSettings(target: target)
                if current
                    return Settings.fromData(content: fields[TargetDefaults::Baseline], source: TargetDefaults::Draft)
                end

                return readDraft(fields: fields)
            end

            currentTargetSettings
        else
            raise ArgumentError.new(Labels::Scope)
        end
    rescue failure
        ISM::Error.propagate(failure)
    end

    private def policyRow(label, value, colour = PaintPolicy::White)
        if label.in?(Labels::Preferred, Labels::Alternatives, Labels::MethodsTitle)
            colour = PaintPolicy::Implementation
        end

        Core::Interface.field(label: label, value: value, colour: colour, span: Labels::Width)
    rescue failure
        ISM::Error.propagate(failure)
    end

    private def policyDetail(index)
        Core::Display.heading(text: Labels::Labels[index])
        policyRow(label: Labels::Identifier, value: Labels::Names[index], colour: PaintPolicy::Purple)
        policyRow(label: Labels::DefaultLabel, value: Rules.values(settings: Settings.new)[index])
        policyRow(label: Labels::HostLabel, value: Rules.values(settings: @hostSettings)[index])

        if TargetRegistry.root != "/"
            active = Rules.values(settings: policySettings(scope: Labels::Target, current: true))[index]
            wanted = Rules.values(settings: policySettings(scope: Labels::Target))[index]

            policyRow(label: Labels::TargetLabel, value: active)

            if wanted != active
                policyRow(label: Labels::Requested, value: wanted, colour: PaintPolicy::Amber)
            end
        end

        puts
        if methods = Labels::Methods[Labels::Names[index]]?
            policyRow(label: Labels::MethodsTitle, value: methods.join(", "))
            puts
        end

        Core::Interface.paragraph(text: Labels::Descriptions[index])

        if Labels::Names[index] == Labels::Integrity
            Core::Interface.paragraph(text: Labels::FormatInfo)
            Core::Interface.paragraph(text: Labels::FuseNote)
            Core::Interface.paragraph(text: Labels::ReducedFiles)
            Core::Interface.paragraph(text: Labels::ReducedCopy)
        end

        if index < 3 || Labels::Names[index].in?(Labels::ElfInspection, Labels::Source, Labels::Confidential)
            Core::Interface.paragraph(text: Labels::Foundation)
        else
            Core::Display.heading(text: Labels::WhenDisabled)
            Core::Interface.paragraph(text: Labels::Effects[index - 3])
        end

        puts
        hint = case index
               when 2 then Labels::Verify
               when 4 then Labels::Audit
               else Labels::Manual
               end

        puts Core::Interface.hint(text: hint)
    rescue failure
        ISM::Error.propagate(failure)
    end

    private def policyView(settings, host, snapshot = false)
        values = Rules.values(settings: settings)

        if !settings.securityProfile.empty?
            policyRow(label: Labels::Profile, value: settings.securityProfile, colour: PaintPolicy::Purple)
        end

        showPreferences(settings: settings)

        unless snapshot
            puts Labels::Table
        end

        values.each_with_index do |state, i|
            if snapshot
                policyRow(label: Labels::Labels[i], value: state)
                next
            end

            effective = if [Labels::KernelCheck, Labels::Preverification].includes?(Labels::Names[i]) && settings.dependencyIntegrity == Labels::Off
                            Labels::Skipped
                        elsif state == Labels::Off
                            Labels::Off
                        elsif !host
                            Labels::Activation
                        elsif Labels::Methods.has_key?(Labels::Names[i])
                            implementationStatus(settings: settings, name: Labels::Names[i], state: state)
                        elsif i >= 6
                            Labels::Preflight
                        elsif i >= 4 && state == Labels::Auto
                            Labels::ByCatalogue
                        else
                            Labels::Enabled
                        end
            colour = case effective
                     when Labels::Enabled then PaintPolicy::Green
                     when Labels::Off, Labels::Unavailable then PaintPolicy::SoftRed
                     else PaintPolicy::Amber
                     end

            stateColour = Core::Colour.value(label: "", text: state)

            puts "    #{Labels::Labels[i].ljust(Labels::Width)}#{state.ljust(16).colorize(stateColour)}#{effective.colorize(colour)}"
        end
    rescue failure
        ISM::Error.propagate(failure)
    end

    private def securityOverview(scope)
        if scope && !{Labels::Host, Labels::Target}.includes?(scope.downcase)
            return policyDetail(index: policyIndex(name: scope))
        end

        if !scope || scope.downcase == Labels::Host
            Core::Display.heading(text: Labels::HostTitle)
            policyView(settings: @hostSettings, host: true)
        end

        if scope.try(&.downcase) == Labels::Target || (!scope && TargetRegistry.root != "/")
            current = policySettings(scope: Labels::Target, current: true)
            requested = policySettings(scope: Labels::Target)

            Core::Display.heading(text: Labels::TargetTitle)
            policyRow(label: Labels::TargetLabel, value: Core::Display.safe(text: TargetRegistry.root), colour: PaintPolicy::Purple)
            policyView(settings: current, host: false)
            securityChanges(before: current, after: requested, host: false, pending: true)
        end

        puts
        puts Core::Interface.hint(text: Labels::Inspection)
    rescue failure
        ISM::Error.propagate(failure)
    end

    private def securityChanges(before, after, host, pending = false)
        previous = Rules.values(settings: before)
        values = Rules.values(settings: after)
        changed = values.each_index.select { |i| previous[i] != values[i] }.to_a

        if changed.empty? && before.fallbackRules == after.fallbackRules && before.securityProfile == after.securityProfile
            return false
        end

        Core::Display.heading(text: pending ? Labels::PendingTitle : (host ? Labels::HostTitle : Labels::TargetTitle))

        unless after.securityProfile.empty?
            policyRow(label: Labels::Profile, value: after.securityProfile, colour: PaintPolicy::Purple)
        else
            if !before.securityProfile.empty?
                policyRow(label: Labels::Profile, value: Labels::NoProfile)
            end
        end

        if before.fallbackRules != after.fallbackRules
            showRuleChanges(before: before, after: after)
        end

        unless changed.empty?
            puts Labels::Changes
        end

        changed.each do |i|
            colour = values[i] == Labels::Off ? PaintPolicy::SoftRed : PaintPolicy::Amber

            current = Core::Colour.value(label: "", text: previous[i])
            requested = Core::Colour.value(label: "", text: values[i], fallback: colour)

            puts "    #{Labels::Labels[i].ljust(Labels::Width)}#{previous[i].ljust(13).colorize(current)}→  #{values[i].colorize(requested)}"
        end

        if after.filesystemIsolation != Labels::Off && after.dependencyIntegrity == Labels::Off && (changed.includes?(3) || changed.includes?(6))
            Core::Interface.paragraph(text: Labels::Effects.first)
        end

        changed.each do |i|
            if values[i] == Labels::Off
                puts "    #{Labels::Effects[i - 3].colorize(PaintPolicy::Amber)}"
            elsif previous[i] == Labels::Required
                puts (Labels::Reduced % Labels::Labels[i]).colorize(PaintPolicy::Amber)
            end
        end

        unless host
            puts
            puts Core::Interface.emphasis(text: Labels::Future)
            policyRow(label: Labels::HostChecks, value: @hostSettings.vulnerabilityChecks)
            policyRow(label: Labels::HostIntegrity, value: @hostSettings.dependencyIntegrity)
        end

        true
    rescue failure
        ISM::Error.propagate(failure)
    end

    private def securitySummary
        scopes = [Labels::Host]

        if TargetRegistry.root != "/" && targetMounted? && !TargetRegistry.pending
            scopes << Labels::Target
        end

        scopes.each do |scope|
            settings = policySettings(scope: scope)
            defaults = Rules.values(settings: Settings.new)
            values = Rules.values(settings: settings)

            if defaults == values && settings.securityProfile.empty? && settings.fallbackRules == Labels::Equivalent
                next
            end

            Core::Display.heading(text: scope == Labels::Host ? Labels::HostTitle : Labels::TargetTitle)

            unless settings.securityProfile.empty?
                policyRow(label: Labels::Profile, value: settings.securityProfile, colour: PaintPolicy::Purple)
            end

            showPreferences(settings: settings)

            values.each_with_index do |state, i|
                if state != defaults[i]
                    policyRow(label: Labels::Labels[i], value: state, colour: {Labels::Off, Labels::Unavailable}.includes?(state) ? PaintPolicy::SoftRed : PaintPolicy::Green)
                end
            end
        end
    rescue failure
        ISM::Error.propagate(failure)
    end

    private def editPolicy(settings, index, value)
        state = Labels::States.find { |entry| entry.downcase == value.downcase } || raise ArgumentError.new(Labels::State)

        case index
        when 3
            settings.dependencyIntegrity = state
        when 4
            settings.vulnerabilityChecks = state
        when 5
            settings.catalogueFreshness = state
        when 6
            settings.filesystemIsolation = state
        when 7
            settings.processIsolation = state
        when 8
            settings.networkIsolation = state
        when 9
            settings.resourceRestrictions = state
        when 10
            settings.systemCallFiltering = state
        when 11
            settings.individualCompilationPolicies = state
        when 12
            settings.individualArgumentRestrictions = state
        when 13
            settings.compilationMeasurement = state
        when 14
            settings.compilationAnalysis = state
        when 15
            settings.dependencyPreverification = state
        when 16
            settings.kernelDependencyVerification = state
        when 20
            settings.storageRecovery = state
        when 17
            settings.workspaceIntegrity = state
        when 18, 19, 21
            unless state == Labels::Required
                raise ArgumentError.new(Labels::Foundation)
            end
        else
            raise ArgumentError.new(Labels::Foundation)
        end
    rescue failure
        ISM::Error.propagate(failure)
    end

    private def snapshot(name)
        unless Integrity.profiles.includes?(name)
            raise ArgumentError.new(Labels::Missing)
        end

        content = Integrity.profileFile(name: name)
        settings = Settings.new
        seen = Set(Int32).new

        content.lines.each do |line|
            key, delimiter, value = line.partition(": ")
            if key == Labels::Preferences
                unless !delimiter.empty? && seen.add?(-1)
                    raise ArgumentError.new(Labels::Invalid)
                end

                settings.fallbackRules = value
                next
            end

            i = policyIndex(name: key)

            unless !delimiter.empty? && seen.add?(i)
                raise ArgumentError.new(Labels::Invalid)
            end

            case i
            when 3 then settings.dependencyIntegrity = value
            when 4 then settings.vulnerabilityChecks = value
            when 5 then settings.catalogueFreshness = value
            when 6 then settings.filesystemIsolation = value
            when 7 then settings.processIsolation = value
            when 8 then settings.networkIsolation = value
            when 9 then settings.resourceRestrictions = value
            when 10 then settings.systemCallFiltering = value
            when 11 then settings.individualCompilationPolicies = value
            when 12 then settings.individualArgumentRestrictions = value
            when 13 then settings.compilationMeasurement = value
            when 14 then settings.compilationAnalysis = value
            when 15 then settings.dependencyPreverification = value
            when 16 then settings.kernelDependencyVerification = value
            when 20 then settings.storageRecovery = value
            when 17 then settings.workspaceIntegrity = value
            when 18, 19, 21
                unless value == Labels::Required
                    raise ArgumentError.new(Labels::Foundation)
                end
            else raise ArgumentError.new(Labels::Foundation)
            end
        end

        if seen.empty?
            raise ArgumentError.new(Labels::Invalid)
        end

        settings.securityProfile = name

        Rules.validate(settings: settings)
        settings
    rescue failure
        ISM::Error.propagate(failure)
    end

    private def confirmPolicy(text)
        Storage::View.ask(text: text, warning: true)
        accepted = getUserAgreement

        puts
        accepted
    rescue failure
        ISM::Error.propagate(failure)
    end

    private def policyProfiles(option)
        names = Integrity.profiles

        if option.is_a?(SecurityAction::Profile::List)
            Core::Display.heading(text: Labels::Profiles)

            if names.empty?
                puts Labels::None
            end

            names.each { |item| puts "    #{item.colorize(PaintPolicy::Purple)}" }
            return
        end

        name = Integrity.profileName(name: ARGV[3])

        case option
        when SecurityAction::Profile::Save
            settings = policySettings(scope: ARGV[4])
            values = Rules.values(settings: settings)
            content = (3...Labels::Names.size).map { |i| "#{Labels::Names[i]}: #{values[i]}\n" }.join

            content += "#{Labels::Preferences}: #{settings.fallbackRules}\n"

            if names.includes?(name)
                if Integrity.profileFile(name: name) == content
                    puts Labels::Same
                    return
                end

                unless confirmPolicy(text: Labels::Replace)
                    return
                end
            end

            Integrity.profileFile(name: name, content: content)
            puts Labels::Saved
        when SecurityAction::Profile::Show
            Core::Display.heading(text: Labels::Profiles)
            policyView(settings: snapshot(name: name), host: false, snapshot: true)
        when SecurityAction::Profile::Delete
            unless names.includes?(name)
                raise ArgumentError.new(Labels::Missing)
            end

            if confirmPolicy(text: Labels::Delete)
                Integrity.profileFile(name: name, delete: true)
                puts Labels::Removed
            end
        end
    rescue failure
        ISM::Error.propagate(failure)
    end

    private def policyEdit(option)
        apply = option.is_a?(SecurityAction::Profile::Apply)
        scope = apply ? ARGV.last : scopedName
        host = scope.downcase == Labels::Host
        before = policySettings(scope: scope)
        after = Settings.fromData(content: before.toData, source: Labels::Changes)

        if apply || (option.longText == Labels::Reset && ARGV.size == 3)
            selection = apply ? snapshot(name: Integrity.profileName(name: ARGV[3])) : Settings.new
            after.securityProfile = selection.securityProfile
            after.dependencyIntegrity = selection.dependencyIntegrity
            after.fallbackRules = selection.fallbackRules
            after.vulnerabilityChecks = selection.vulnerabilityChecks
            after.catalogueFreshness = selection.catalogueFreshness
            after.filesystemIsolation = selection.filesystemIsolation
            after.processIsolation = selection.processIsolation
            after.networkIsolation = selection.networkIsolation
            after.resourceRestrictions = selection.resourceRestrictions
            after.systemCallFiltering = selection.systemCallFiltering
            after.individualCompilationPolicies = selection.individualCompilationPolicies
            after.individualArgumentRestrictions = selection.individualArgumentRestrictions
            after.compilationMeasurement = selection.compilationMeasurement
            after.compilationAnalysis = selection.compilationAnalysis
            after.dependencyPreverification = selection.dependencyPreverification
            after.storageRecovery = selection.storageRecovery
            after.workspaceIntegrity = selection.workspaceIntegrity
            after.kernelDependencyVerification = selection.kernelDependencyVerification
        else
            changeProtection(settings: after, action: option.longText)

            if !after.securityProfile.empty? && before.toData != after.toData
                after.securityProfile = after.securityProfile.rchop(Labels::Custom) + Labels::Custom
            end
        end

        Rules.validate(settings: after)

        unless securityChanges(before: before, after: after, host: host)
            puts Labels::Same
            return
        end

        if host
            if confirmPolicy(text: Labels::HostQuestion)
                after.storeProtections
                @hostSettings = after

                puts Labels::Updated
            end
        else
            @requestedTargetSettings = after
        end
    rescue failure
        ISM::Error.propagate(failure)
    end

    def manageSecurity(option)
        case option
        when SecurityAction::Show
            if ARGV[2]?
                policyDetail(index: policyIndex(name: ARGV[2]))
            else
                securityOverview(scope: nil)
            end
        when SecurityAction::Scope
            if ARGV[2]?
                protectionSupport(scope: scopedName, index: policyIndex(name: ARGV[2]))
            else
                securityOverview(scope: scopedName)
            end
        when SecurityAction::History
            installedTargets(names: ARGV[2..]).each do |item|
                Core::Display.heading(text: Labels::History)
                Core::Notification::CatalogueDisplay.title(software: item)
                policyRow(label: Labels::Generation, value: item.installationGeneration)
                policyRow(label: Labels::Record, value: Labels::Verified, colour: PaintPolicy::Green)

                if item.protectionHistory.empty?
                    puts Labels::Unrecorded
                else
                    states = item.protectionHistory.split(Labels::Separator)
                    details = states.pop?

                    unless states.size == Labels::Names.size
                        raise ArgumentError.new(Labels::InvalidHistory)
                    end

                    policyRow(label: Labels::Applied, value: details.to_s)

                    states.each_with_index do |state, i|
                        policyRow(label: Labels::Labels[i], value: state, colour: {Labels::Off, Labels::Unavailable}.includes?(state) ? PaintPolicy::SoftRed : PaintPolicy::Green)
                    end
                end
            end
        when SecurityAction::Change, SecurityAction::Profile::Apply
            policyEdit(option: option)
        else
            policyProfiles(option: option)
        end
    rescue error : ArgumentError
        Core::Notification.error(message: error.message.to_s, error: nil)
        exitProgram(code: Core::ExitCode::InvalidSetting)
    rescue failure
        ISM::Error.propagate(failure)
    end
end
