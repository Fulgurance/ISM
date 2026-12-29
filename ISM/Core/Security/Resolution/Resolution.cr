module ISM::Core::Security::Resolution

    alias D = Policy::Default

    enum Guarantee
        AuthenticatedContents
        AuthenticatedMetadata
        RestrictedView
        AuthenticatedStructure
        ContinuousContentVerification
        ContinuousStructureProtection
        CommandCounts
        ArgumentCounts
    end

    record Implementation, name : String, guarantees : Array(Guarantee), requirements : Array(String)
    record Decision, selected : Implementation, missing : Array(Guarantee), reason : String, attachment : String = ""

    class Preferences
        property global = D::Equivalent
        getter overrides = Hash(String, String).new
        getter preferred = Hash(String, String).new
        getter alternatives = Hash(String, Array(String)).new

        getter attachments : Array(String) = D::Attachments.dup
        property automaticAttachment = true

        def allowed(method)
            case method
            when D::Verity
                attachments & [D::Loop]
            when D::FsImage
                fallback(name: D::Integrity) == D::Off ? attachments.first(1) : attachments.dup
            else
                [] of String
            end
        rescue failure
            ISM::Error.propagate(failure)
        end

        def changeAttachment(action, value)
            if action == D::SetAttachment && value.downcase == D::Auto.downcase
                @automaticAttachment = true
                @attachments = D::Attachments.dup
                return
            end

            item = D::Attachments.find { |entry| entry.downcase == value.downcase } || raise ArgumentError.new(D::InvalidAttachment)

            case action
            when D::SetAttachment
                @attachments = [item]
            when D::AddAttachment
                if attachments.includes?(item)
                    return
                end

                attachments << item
            when D::RemoveAttachment
                if attachments == [item]
                    raise ArgumentError.new(D::InvalidAttachment)
                end

                attachments.delete(item)
            else
                raise ArgumentError.new(D::InvalidAttachment)
            end

            @automaticAttachment = false
        rescue failure
            ISM::Error.propagate(failure)
        end

        def fallback(name)
            overrides.fetch(name, global)
        rescue failure
            ISM::Error.propagate(failure)
        end

        def preference(name)
            preferred.fetch(name, D::Auto)
        rescue failure
            ISM::Error.propagate(failure)
        end

        def encode
            parts = [global]

            D::Names.each do |name|
                if overrides.has_key?(name) || preferred.has_key?(name) || alternatives.has_key?(name)
                    parts << [name, overrides.fetch(name, D::Inherit), preference(name: name), alternatives.fetch(name, [] of String).sort.join("+")].join(",")
                end
            end

            unless automaticAttachment
                parts << ([D::Attachment] + attachments).join(",")
            end

            parts.join(";")
        rescue failure
            ISM::Error.propagate(failure)
        end

        def change(name, action, value)
            if D::AttachmentActions.includes?(action)
                unless name == D::Integrity
                    raise ArgumentError.new(D::InvalidAttachment)
                end

                return changeAttachment(action: action, value: value)
            end

            if action == D::SetFallback
                mode = [D::Equivalent, D::ReducedMode, D::Off, D::Inherit].find { |item| item.downcase == value.downcase } || raise ArgumentError.new(D::InvalidFallback)

                if name.empty?
                    if mode == D::Inherit
                        raise ArgumentError.new(D::InvalidFallback)
                    end

                    @global = mode
                elsif mode == D::Inherit
                    overrides.delete(name)
                else
                    overrides[name] = mode
                end

                return
            end

            choices = D::Methods[name]? || raise ArgumentError.new(D::InvalidMethod)

            if action == D::SetImplementation && value.downcase == D::Auto.downcase
                preferred.delete(name)
                return
            end

            method = choices.find { |item| item.downcase == value.downcase } || raise ArgumentError.new(D::InvalidMethod)
            standby = alternatives.fetch(name, [] of String)

            case action
            when D::SetImplementation
                preferred[name] = method
                standby.delete(method)
            when D::AddAlternative
                if preference(name: name) == method
                    raise ArgumentError.new(D::InvalidAlternative)
                end

                standby = standby | [method]
            when D::RemoveAlternative
                standby.delete(method)
            else
                raise ArgumentError.new(D::Invalid)
            end

            if standby.empty?
                alternatives.delete(name)
            else
                alternatives[name] = standby
            end
        rescue failure
            ISM::Error.propagate(failure)
        end
    end

    def self.parse(data : String)
        parts = data.split(';')
        rules = Preferences.new

        rules.change(name: "", action: D::SetFallback, value: parts.shift)

        parts.each do |part|
            fields = part.split(',')
            name = fields.first

            if name == D::Attachment && fields.size.in?(2..3)
                rules.changeAttachment(action: D::SetAttachment, value: fields[1])

                if extra = fields[2]?
                    rules.changeAttachment(action: D::AddAttachment, value: extra)
                end

                next
            end

            unless fields.size == 4 && D::Names[3..].includes?(name)
                raise ArgumentError.new(D::Invalid)
            end

            rules.change(name: name, action: D::SetFallback, value: fields[1])

            if fields[2] != D::Auto
                rules.change(name: name, action: D::SetImplementation, value: fields[2])
            end

            unless fields[3].empty?
                fields[3].split('+').each do |method|
                    rules.change(name: name, action: D::AddAlternative, value: method)
                end
            end
        end

        unless rules.encode == data
            raise ArgumentError.new(D::Invalid)
        end

        rules
    rescue failure
        ISM::Error.propagate(failure)
    end

    def self.validate(settings)
        rules = parse(data: settings.fallbackRules)

        dependencyPlan(settings: settings)

        if rules.preference(name: D::Integrity) == D::FsFiles &&
           (settings.dependencyIntegrity == D::Required || settings.filesystemIsolation == D::Off || rules.fallback(name: D::Integrity) != D::ReducedMode)
            raise ArgumentError.new(D::FileRestriction)
        end

        if rules.preference(name: D::Integrity) == D::Copy
            unless settings.dependencyIntegrity != D::Required && settings.filesystemIsolation != D::Off && rules.fallback(name: D::Integrity) == D::ReducedMode
                raise ArgumentError.new(D::CopyRestriction)
            end
        end
    rescue failure
        ISM::Error.propagate(failure)
    end

    def self.implementation(name)
        guarantees = case name
                     when D::Bpf, D::Trace
                         [Guarantee::CommandCounts, Guarantee::ArgumentCounts]
                     when D::Verity, D::FsImage, D::FsFiles, D::Copy
                         properties = [Guarantee::AuthenticatedContents, Guarantee::AuthenticatedMetadata, Guarantee::AuthenticatedStructure, Guarantee::RestrictedView]

                         unless name == D::Copy
                             properties << Guarantee::ContinuousContentVerification
                         end

                         if name == D::Verity || name == D::FsImage
                             properties << Guarantee::ContinuousStructureProtection
                         end

                         properties
                     else
                         raise ArgumentError.new(D::InvalidMethod)
                     end

        Implementation.new(name: name, guarantees: guarantees, requirements: D::Requirements.fetch(name, [] of String))
    rescue failure
        ISM::Error.propagate(failure)
    end

    # Only an explicit capability result can advance to another candidate.
    # Exceptions, including failed integrity checks, propagate immediately.
    def self.candidate(name, state, rules, &probe : String -> String?)
        choices = D::Methods[name]
        expected = implementation(name: choices.first).guarantees
        preference = rules.preference(name: name)
        order = preference == D::Auto ? choices : [preference] | choices
        fallback = rules.fallback(name: name)
        reasons = [] of String

        order.each_with_index do |method, index|
            if index > 0 && fallback == D::Off
                break
            end

            if method == D::FsFiles && preference != method && !rules.alternatives.fetch(name, [] of String).includes?(method)
                next
            end

            candidate = implementation(name: method)
            missing = expected - candidate.guarantees

            if !missing.empty? && (state == D::Required || fallback != D::ReducedMode)
                next
            end

            if problem = yield method
                reasons << "#{method} (#{problem})"
                next
            end

            return Decision.new(selected: candidate, missing: missing, reason: reasons.join(", "))
        end

        {nil, reasons.join(", ")}
    rescue failure
        ISM::Error.propagate(failure)
    end

    def self.resolve(name, state, rules, &probe : String -> String?)
        result = candidate(name: name, state: state, rules: rules) { |method| yield method }

        if result.is_a?(Decision)
            return result
        end

        raise IO::Error.new(D::NoMethod % {name, result.last})
    rescue failure
        ISM::Error.propagate(failure)
    end

    def self.dependencyMethods(rules)
        selected = rules.preferred.fetch(D::Integrity, D::Verity)
        methods = [selected] | rules.alternatives.fetch(D::Integrity, [] of String)

        if selected == D::Verity && !rules.attachments.includes?(D::Loop)
            if rules.fallback(name: D::Integrity) == D::Off
                raise ArgumentError.new(D::NoAttachment)
            end

            methods = [D::FsImage] | methods
        end

        methods.reject { |item| item == D::Verity && !rules.attachments.includes?(D::Loop) }
    rescue failure
        ISM::Error.propagate(failure)
    end

    def self.dependencyPlan(settings)
        result = Hash(String, Array(String)).new

        unless settings.dependencyIntegrity == D::Off
            rules = parse(data: settings.fallbackRules)

            dependencyMethods(rules: rules).each do |method|
                unless method == D::Copy
                    result[method] = rules.allowed(method: method)
                end
            end
        end

        result
    rescue failure
        ISM::Error.propagate(failure)
    end

    def self.requirements(settings)
        rules = parse(data: settings.fallbackRules)
        result = [] of String

        {D::Integrity => settings.dependencyIntegrity, D::Measurement => settings.compilationMeasurement}.each do |name, state|
            if state == D::Off
                next
            end

            selected = rules.preferred.fetch(name, D::Methods[name].first)
            methods = name == D::Integrity ? dependencyMethods(rules: rules) : [selected] | rules.alternatives.fetch(name, [] of String)

            methods.each do |method|
                result.concat(implementation(name: method).requirements)
            end
        end

        result.uniq
    rescue failure
        ISM::Error.propagate(failure)
    end

    def self.unavailable(method, settings) : String?
        case method
        when D::Verity, D::FsImage
            allowed = parse(data: settings.fallbackRules).allowed(method: method)

            if allowed.empty?
                return D::NoAttachment
            end

            if missing = ISM::Integrity.imageMissing(method: method)
                return missing
            end

            controls = [] of String

            unless allowed.includes?(D::Direct)
                controls << Linux::LoopDevice::Default::Control
            end

            if method == D::Verity
                controls << D::MapperControl
            end

            controls.each do |path|
                begin
                    File.info(path: path, follow_symlinks: false)
                rescue File::NotFoundError
                    return D::MissingTool % path
                end
            end
        when D::FsFiles
            if settings.filesystemIsolation == D::Off
                return D::FileRestriction
            end

            return ISM::Integrity.imageMissing(method: method)
        when D::Copy
            if settings.filesystemIsolation == D::Off
                return D::CopyRestriction
            end
        when D::Bpf, D::Trace
            unless File.exists?(Measurement::Default::Monitor)
                return D::MissingTool % Measurement::Default::Monitor
            end

            if method == D::Bpf && !File.exists?(D::TraceEvent)
                return D::MissingTool % D::TraceEvent
            end

            if method == D::Trace && !File.exists?(D::TraceTool)
                return D::MissingTool % D::TraceTool
            end
        else
            raise ArgumentError.new(D::InvalidMethod)
        end

        nil
    rescue failure
        ISM::Error.propagate(failure)
    end
end
