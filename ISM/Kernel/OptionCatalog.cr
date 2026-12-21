module ISM

    class KernelOptionCatalog

        module Default

            RecursiveKconfigSourceText = "Recursive Kconfig source: %s"
            UnmatchedInText = "Unmatched %s in %s"

            enum ValueKind : UInt8
                Integer
                Hexadecimal
                Text
            end

            KconfigKeywords = { :config => "config",
                                :menuconfig => "menuconfig",
                                :bool => "bool",
                                :tristate => "tristate",
                                :defBool => "def_bool",
                                :defTristate => "def_tristate",
                                :string => "string",
                                :hex => "hex",
                                :int => "int",
                                :dependsOn => "depends on",
                                :if => "if",
                                :endif => "endif",
                                :menu => "menu",
                                :endmenu => "endmenu",
                                :choice => "choice",
                                :endchoice => "endchoice",
                                :comment => "comment",
                                :mainmenu => "mainmenu",
                                :source => "source",
                                :prompt => "prompt",
                                :default => "default",
                                :transitional => "transitional",
                                :help => "help"}

            module Patterns

                Comment = /"(?:\\.|[^"\\])*"|#.*$/
                SymbolDefinition = /\A(?:#{Default::KconfigKeywords[:config]}|#{Default::KconfigKeywords[:menuconfig]})\s+([A-Za-z0-9_]+)\z/
                Type = /\A(#{Default::KconfigKeywords[:bool]}|#{Default::KconfigKeywords[:tristate]}|#{Default::KconfigKeywords[:defBool]}|#{Default::KconfigKeywords[:defTristate]}|#{Default::KconfigKeywords[:string]}|#{Default::KconfigKeywords[:hex]}|#{Default::KconfigKeywords[:int]})(?:\s+(.*))?\z/
                Prompt = /\A"((?:\\.|[^"\\])*)"(?:\s+#{Default::KconfigKeywords[:if]}\s+(.+))?\z/
                Source = /\A#{Default::KconfigKeywords[:source]}\s+"([^"]+)"\z/

            end

        end

        struct Scope

            getter kind : String
            getter conditions : Array(String)

            def initialize(@kind : String, @conditions : Array(String))
            end

            def copy_with(kind _kind = @kind, conditions _conditions = @conditions)
                return self.class.new(kind: _kind, conditions: _conditions)
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

        end

        private struct SourceFile

            getter file : File
            getter path : String
            getter scopes : Array(Scope)
            getter inheritedScopeCount : Int32

            def initialize(@file : File, @path : String, @scopes : Array(Scope), @inheritedScopeCount : Int32)
            end

            def copy_with(file _file = @file, path _path = @path, scopes _scopes = @scopes, inheritedScopeCount _inheritedScopeCount = @inheritedScopeCount)
                return self.class.new(file: _file, path: _path, scopes: _scopes, inheritedScopeCount: _inheritedScopeCount)
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

        end

        class Definition

            getter name : String
            getter inherited : Array(String)
            getter conditions = Array(String).new
            getter prompts = Array(String).new
            getter promptLabels = Array(String).new
            property kind = ""
            property transitional = false
            getter defaults = Array(String).new
            getter help = Array(String).new

            # Records one declaration and the conditions enclosing it.
            # Example: USB inside "if PCI" inherits PCI.
            def initialize(@name : String, @inherited : Array(String))
            end

        end

        getter definitions = Hash(String, Array(Definition)).new
        @sourceArchitecture : String

        # Reads one selected kernel tree and expands its architecture includes.
        # Example: x86_64 resolves arch/$(SRCARCH)/Kconfig to arch/x86/Kconfig.
        def initialize(@root : String, architecture : String)
            @sourceArchitecture = self.class.sourceArchitecture(architecture: architecture)
            ISM::Error.guard { readSource(relative: "Kconfig") }
        end

        # Lists Boolean and tristate names that have a prompt in the selected kernel.
        # A prompt can have prerequisites that Kconfig checks when the user tries a change.
        def editableSymbols : Array(String)
            return @definitions.keys.select { |name| editableSymbol?(name: name) }.sort
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        # Excludes hidden, transitional and non-Boolean values from the enable/disable editor.
        def editableSymbol?(name : String) : Bool
            entries = @definitions[name]?

            if !entries || transitional?(name: name) || !entries.any? { |entry| !entry.prompts.empty? }
                return false
            end

            return booleanOrTristate?(name: name)
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        # Reads the declared Boolean or tristate type even for symbols without a prompt.
        def booleanOrTristate?(name : String) : Bool
            entries = @definitions[name]?

            if !entries
                return false
            end

            kinds = {Default::KconfigKeywords[:bool], Default::KconfigKeywords[:tristate],
                     Default::KconfigKeywords[:defBool], Default::KconfigKeywords[:defTristate]}
            return entries.any? { |entry| kinds.includes?(entry.kind) }
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        # Finds the type of a prompted value. Hidden and transitional symbols stay read-only.
        # Example: a prompted int option accepts a decimal integer.
        def editableValueKind(name : String) : Default::ValueKind?
            entries = @definitions[name]?

            if !entries || transitional?(name: name) || !entries.any? { |entry| !entry.prompts.empty? }
                return nil
            end

            return valueKind(name: name)
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        # Reads the declared scalar type even when the symbol has no writable prompt.
        private def scalarValueKind(entries : Array(Definition)) : Default::ValueKind?
            entries.each do |entry|
                case entry.kind
                when Default::KconfigKeywords[:int]
                    return Default::ValueKind::Integer
                when Default::KconfigKeywords[:hex]
                    return Default::ValueKind::Hexadecimal
                when Default::KconfigKeywords[:string]
                    return Default::ValueKind::Text
                end
            end

            return nil
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        # Reports the declared scalar type for requirement validation.
        def valueKind(name : String) : Default::ValueKind?
            entries = @definitions[name]?

            if entries
                return scalarValueKind(entries: entries)
            end

            return nil
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        # Reports whether Kconfig declares a symbol tristate.
        # Example: a Boolean EXPERT returns false even with a module preference.
        def modular?(name : String) : Bool
            if entries = @definitions[name]?
                return entries.any? { |definition| definition.kind == Default::KconfigKeywords[:tristate] || definition.kind == Default::KconfigKeywords[:defTristate] }
            end

            return false
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        # Finds a same-type replacement with one unconditional default from the old symbol.
        # Example: NEW uses "default OLD" and OLD is explicitly marked transitional.
        def transitionalReplacement(name : String) : String?
            candidates = transitionalCandidates(name: name)

            if candidates.size == 1
                return candidates.first
            end
            return nil
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        # Lists declarations that directly read the old value as their only default.
        # Example: NEW defaults to OLD. An ambiguous list is only shown as evidence.
        def transitionalCandidates(name : String) : Array(String)
            entries = @definitions[name]?
            candidates = Array(String).new

            if !entries || entries.size != 1 || !entries.first.transitional
                return candidates
            end

            old = entries.first

            @definitions.each do |candidateName, candidateEntries|
                if candidateEntries.size != 1
                    next
                end

                candidate = candidateEntries.first

                if !candidate.transitional && candidate.kind == old.kind && candidate.defaults == [name]
                    candidates << candidateName
                end
            end

            return candidates.sort
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        # Identifies compatibility symbols omitted by olddefconfig when it writes the new configuration.
        # Example: OLD remains readable in an old .config but is not a final solver target.
        def transitional?(name : String) : Bool
            entries = @definitions[name]?

            if entries
                return entries.any? { |entry| entry.transitional }
            end

            return false
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        # Lists exact matches first, then prefixes and other case-insensitive matches.
        # Example: USB appears before USB_STORAGE and MY_USB_DRIVER.
        def searchSymbols(query : String) : Array(String)
            wanted = query.upcase
            matches = @definitions.keys.select { |name| name.upcase.includes?(wanted) }

            return matches.sort_by do |name|
                normalized = name.upcase

                if normalized == wanted
                    {0, name}
                elsif normalized.starts_with?(wanted)
                    {1, name}
                else
                    {2, name}
                end
            end
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        # Returns the first help description supplied by Kconfig.
        # Example: the database keeps the explanatory help text for USB.
        def description(name : String) : String
            entries = @definitions[name]?

            if entries
                entry = entries.find { |definition| !definition.help.empty? }

                if entry
                    return entry.help.join("\n")
                end
            end

            return ""
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        # Gives searches a readable label when the symbol has no help block.
        def searchDescription(name : String) : String
            help = description(name: name)

            if !help.empty?
                return help
            end

            entries = @definitions[name]?

            if entries
                label = entries.find { |definition| !definition.promptLabels.empty? }

                if label
                    return label.promptLabels.first
                end
            end

            return ""
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        # Builds a solver catalog for the reachable symbols with prompts.
        # Example: if USB_CAMERA needs USB, include USB and its dependencies.
        def solverInputs(names : Array(String), baseline : Hash(String, KernelDependencySolver::Default::KconfigTristate),
                         scalarSettings : Hash(String, String) = Hash(String, String).new,
                         exact : Hash(String, String) = Hash(String, String).new)
            features = Array(KernelDependencySolver::KernelFeature).new
            fixed = Hash(String, KernelDependencySolver::Default::KconfigTristate).new
            pending = names.dup
            seen = Set(String).new
            scalarNames = @definitions.keys.select { |name| !valueKind(name: name).nil? }.to_set

            if @definitions.has_key?("MODULES")
                pending << "MODULES"
            end

            until pending.empty?
                name = pending.pop

                if !seen.add?(name)
                    next
                end

                expression = promptConditions(name: name)
                boolean = booleanOrTristate?(name: name)
                scalar = nil

                if !boolean
                    scalar = exact[name]?
                end

                if expression && (boolean || scalar)
                    feature = KernelDependencySolver::KernelFeature.define(name: name, modular: modular?(name: name), dependsOn: expression)
                    dependency = feature.dependency.specializeScalarConditions(settings: scalarSettings, scalarNames: scalarNames)
                    features << feature.copy_with(dependency: dependency, exactValue: scalar)
                    pending.concat(dependency.referencedSymbols.reject { |symbol| symbol == KernelDependencySolver::Default::UnresolvedScalarReference })
                else
                    fixed[name] = baseline.fetch(name, KernelDependencySolver::Default::KconfigTristate::No)
                end
            end

            return {features, fixed}
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        # Combines visible declarations with OR and each declaration's constraints with AND.
        # Example: separate PCI and OF prompts give "(PCI) || (OF)".
        def promptConditions(name : String) : String?
            entries = @definitions[name]?

            if !entries
                return nil
            end

            alternatives = entries.flat_map do |entry|
                entry.prompts.map do |prompt|
                    terms = entry.inherited + entry.conditions + [prompt]
                    "(#{terms.map { |term| "(#{term})" }.join(" && ")})"
                end
            end

            if alternatives.empty?
                return nil
            end

            return alternatives.uniq.join(" || ")
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        # Returns the ARCH value passed to make, which can differ from SRCARCH.
        # Example: i686 builds with ARCH=i386 and reads Kconfig from arch/x86.
        def self.makeArchitecture(architecture : String) : String
            case architecture
            when "x86_64", "x86"
                return architecture
            when "i386", "i486", "i586", "i686"
                return "i386"
            else
                return sourceArchitecture(architecture: architecture)
            end
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        # Maps Linux architecture aliases to their Kconfig directory names.
        # Example: aarch64 sources are found under arch/arm64.
        def self.sourceArchitecture(architecture : String) : String
            case architecture
            when "x86_64", "i386", "i486", "i586", "i686"
                return "x86"
            when "aarch64"
                return "arm64"
            when "ppc", "ppc64", "ppc64le"
                return "powerpc"
            when "riscv32", "riscv64"
                return "riscv"
            when "mips64", "mips64el", "mipsel"
                return "mips"
            when "sparc64"
                return "sparc"
            when "s390x"
                return "s390"
            when "parisc64"
                return "parisc"
            when "loongarch64"
                return "loongarch"
            else
                if architecture.starts_with?("armv")
                    return "arm"
                end

                return architecture
            end
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        # Reads Kconfig files in include order and resumes each parent after its include.
        # Example: the parent continues on the line after source "drivers/Kconfig".
        private def readSource(relative : String)
            sources = Array(SourceFile).new
            activePaths = Set(String).new
            sources << openKconfigSource(relative: relative, inherited: Array(Scope).new, activePaths: activePaths)

            until sources.empty?
                source = sources.last
                includePath = readUntilKconfigSource(source: source)

                if includePath
                    sources << openKconfigSource(relative: includePath, inherited: source.scopes, activePaths: activePaths)
                else
                    source.file.close
                    sources.pop
                    activePaths.delete(source.path)
                end
            end
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        ensure
            if sources
                until sources.empty?
                    sources.pop.file.close
                end
            end
        end

        # Opens an included file with a copy of its parent's scope list.
        # Example: options included inside "if USB" inherit the USB condition.
        private def openKconfigSource(relative : String, inherited : Array(Scope), activePaths : Set(String)) : SourceFile
            path = File.expand_path(relative, @root)

            if !activePaths.add?(path)
                raise ArgumentError.new((ISM::KernelOptionCatalog::Default::RecursiveKconfigSourceText % {path}))
            end

            return SourceFile.new(File.open(path), path, inherited.dup, inherited.size)
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        # Parses from the current position until an include or the end of the file.
        # Example: source "drivers/Kconfig" returns "drivers/Kconfig" to the caller.
        private def readUntilKconfigSource(source : SourceFile) : String?
            scopes = source.scopes
            current = nil
            helpIndent = nil
            scopeHeader = false

            loop do
                line = readKconfigLine(sourceFile: source.file)

                if line.nil?
                    return nil
                end

                stripped = line.lstrip
                indent = line.size - stripped.size

                if stripped.empty?
                    next
                end

                if helpIndent
                    if helpIndent == -1 && indent > 0
                        helpIndent = indent

                        if current
                            current.help << stripped
                        end
                        next
                    end

                    if helpIndent >= 0 && indent >= helpIndent
                        if current
                            current.help << stripped
                        end
                        next
                    end

                    helpIndent = nil
                end
                text = stripped.gsub(Default::Patterns::Comment) do |part|
                    if part.starts_with?("#")
                        ""
                    else
                        part
                    end
                end.rstrip

                if text.empty?
                    next
                end

                case text
                when Default::KconfigKeywords[:help]
                    helpIndent = -1
                when .starts_with?("#{Default::KconfigKeywords[:dependsOn]} ")
                    conditions = text.lchop("#{Default::KconfigKeywords[:dependsOn]} ").strip

                    if current
                        current.conditions << conditions
                    elsif scopeHeader
                        scopes.last.conditions << conditions
                    end
                when .starts_with?("#{Default::KconfigKeywords[:if]} ")
                    scopes << Scope.new(Default::KconfigKeywords[:if], [text.lchop("#{Default::KconfigKeywords[:if]} ").strip])
                    current = nil
                    scopeHeader = false
                when .starts_with?("#{Default::KconfigKeywords[:menu]} ")
                    scopes << Scope.new(Default::KconfigKeywords[:menu], [] of String)
                    current = nil
                    scopeHeader = true
                when Default::KconfigKeywords[:choice], .starts_with?("#{Default::KconfigKeywords[:choice]} ")
                    scopes << Scope.new(Default::KconfigKeywords[:choice], [] of String)
                    current = nil
                    scopeHeader = true
                when .starts_with?("#{Default::KconfigKeywords[:comment]} "), .starts_with?("#{Default::KconfigKeywords[:mainmenu]} ")
                    current = nil
                    scopeHeader = false
                when Default::KconfigKeywords[:endif], Default::KconfigKeywords[:endmenu], Default::KconfigKeywords[:endchoice]
                    if scopes.size <= source.inheritedScopeCount || scopes.last.kind != text.lchop("end")
                        raise ArgumentError.new((ISM::KernelOptionCatalog::Default::UnmatchedInText % {text, source.path}))
                    end

                    scopes.pop
                    current = nil
                    scopeHeader = false
                else
                    includeMatch = Default::Patterns::Source.match(text)

                    if includeMatch
                        return includeMatch[1].gsub("$(SRCARCH)", @sourceArchitecture).gsub("$(HEADER_ARCH)", @sourceArchitecture)
                    end

                    match = Default::Patterns::SymbolDefinition.match(text)

                    if match
                        current = Definition.new(match[1], scopes.flat_map { |scope| scope.conditions })
                        scopeHeader = false
                        entries = @definitions[current.name] ||= Array(Definition).new
                        entries << current
                    elsif current
                        readProperties(entry: current, text: text)
                    end
                end
            end
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        # Joins backslash-continued Kconfig statements before parsing.
        # Example: "depends on A && \\" and "B" become one dependency.
        private def readKconfigLine(sourceFile : File) : String?
            continued = nil

            loop do
                line = sourceFile.gets(chomp: true)

                if line.nil?
                    break
                end

                if !line.ends_with?('\\')
                    if continued
                        continued << line
                        return continued.to_s
                    end

                    return line
                end

                if continued.nil?
                    continued = String::Builder.new
                end

                continued << line[0...-1] << ' '
            end

            if continued
                return continued.to_s
            end

            return nil
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        # Extracts type and prompt visibility from a symbol declaration.
        # Example: 'tristate "USB driver" if USB' adds a prompt guarded by USB.
        private def readProperties(entry : Definition, text : String)
            prompt = nil

            type = Default::Patterns::Type.match(text)

            if type
                entry.kind = type[1]
                if entry.kind == Default::KconfigKeywords[:defBool] || entry.kind == Default::KconfigKeywords[:defTristate]
                    entry.defaults << (type[2]? || "")
                else
                    prompt = type[2]?
                end
            elsif text == Default::KconfigKeywords[:transitional]
                entry.transitional = true
            elsif text.starts_with?("#{Default::KconfigKeywords[:default]} ")
                entry.defaults << text.lchop("#{Default::KconfigKeywords[:default]} ").strip
            elsif text.starts_with?("#{Default::KconfigKeywords[:prompt]} ")
                prompt = text.lchop("#{Default::KconfigKeywords[:prompt]} ").strip
            end

            if prompt && (match = Default::Patterns::Prompt.match(prompt))
                entry.promptLabels << match[1].gsub(/\\(["\\])/, "\\1")
                entry.prompts << (match[2]? || "y")
            end
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

    end

end
