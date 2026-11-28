module ISM

    class KernelOptionCatalog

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
                            :help => "help"}

        module Patterns

            Comment = /"(?:\\.|[^"\\])*"|#.*$/
            SymbolDefinition = /\A(?:#{KconfigKeywords[:config]}|#{KconfigKeywords[:menuconfig]})\s+([A-Za-z0-9_]+)\z/
            Type = /\A(#{KconfigKeywords[:bool]}|#{KconfigKeywords[:tristate]}|#{KconfigKeywords[:defBool]}|#{KconfigKeywords[:defTristate]}|#{KconfigKeywords[:string]}|#{KconfigKeywords[:hex]}|#{KconfigKeywords[:int]})(?:\s+(.*))?\z/
            Prompt = /\A"(?:\\.|[^"\\])*"(?:\s+#{KconfigKeywords[:if]}\s+(.+))?\z/
            Source = /\A#{KconfigKeywords[:source]}\s+"([^"]+)"\z/

        end

        record Scope, kind : String, conditions : Array(String)

        class Definition

            getter name : String
            getter inherited : Array(String)
            getter conditions = Array(String).new
            getter prompts = Array(String).new
            property kind = ""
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
            readSource(relative: "Kconfig", inherited: Array(Scope).new, active: Set(String).new)
        end

        # Reports whether Kconfig declares a symbol tristate.
        # Example: a Boolean EXPERT returns false even with a module preference.
        def modular?(name : String) : Bool
            if entries = @definitions[name]?
                return entries.any? { |definition| definition.kind == KconfigKeywords[:tristate] || definition.kind == KconfigKeywords[:defTristate] }
            end

            return false
        end

        # Returns the first description supplied by a symbol declaration.
        # Example: the database keeps the explanatory help text for USB.
        def description(name : String) : String
            entries = @definitions[name]?

            if entries
                if entry = entries.find { |definition| !definition.help.empty? }
                    return entry.help.join("\n")
                end
            end

            return ""
        end

        # Builds a solver catalog for the reachable symbols with prompts.
        # Example: if USB_CAMERA needs USB, include USB and its dependencies.
        def solverInputs(names : Array(String), baseline : Hash(String, KernelDependencySolver::KconfigTristate))
            features = Array(KernelDependencySolver::KernelFeature).new
            fixed = Hash(String, KernelDependencySolver::KconfigTristate).new
            pending = names.dup
            seen = Set(String).new

            if @definitions.has_key?("MODULES")
                pending << "MODULES"
            end

            until pending.empty?
                name = pending.pop

                if !seen.add?(name)
                    next
                end

                if expression = promptConditions(name: name)
                    feature = KernelDependencySolver::KernelFeature.define(name: name, modular: modular?(name: name), dependsOn: expression)
                    features << feature
                    pending.concat(feature.dependency.referencedSymbols)
                else
                    fixed[name] = baseline.fetch(name, KernelDependencySolver::KconfigTristate::No)
                end
            end

            return {features, fixed}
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
        end

        # Reads a source file with its enclosing menu, choice and if conditions.
        # Example: sourcing a file inside "if USB" gives its entries that guard.
        private def readSource(relative : String, inherited : Array(Scope), active : Set(String))
            path = File.expand_path(relative, @root)

            if !active.add?(path)
                raise ArgumentError.new("Recursive Kconfig source: #{path}")
            end

            scopes = inherited.dup
            current = nil
            helpIndent = nil
            scopeHeader = false

            eachKconfigLine(path: path) do |line|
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
                text = stripped.gsub(Patterns::Comment) do |part|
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
                when KconfigKeywords[:help]
                    helpIndent = -1
                when .starts_with?("#{KconfigKeywords[:dependsOn]} ")
                    conditions = text.lchop("#{KconfigKeywords[:dependsOn]} ").strip

                    if current
                        current.conditions << conditions
                    elsif scopeHeader
                        scopes.last.conditions << conditions
                    end
                when .starts_with?("#{KconfigKeywords[:if]} ")
                    scopes << Scope.new(KconfigKeywords[:if], [text.lchop("#{KconfigKeywords[:if]} ").strip])
                    current = nil
                    scopeHeader = false
                when .starts_with?("#{KconfigKeywords[:menu]} ")
                    scopes << Scope.new(KconfigKeywords[:menu], [] of String)
                    current = nil
                    scopeHeader = true
                when KconfigKeywords[:choice], .starts_with?("#{KconfigKeywords[:choice]} ")
                    scopes << Scope.new(KconfigKeywords[:choice], [] of String)
                    current = nil
                    scopeHeader = true
                when .starts_with?("#{KconfigKeywords[:comment]} "), .starts_with?("#{KconfigKeywords[:mainmenu]} ")
                    current = nil
                    scopeHeader = false
                when KconfigKeywords[:endif], KconfigKeywords[:endmenu], KconfigKeywords[:endchoice]
                    if scopes.size <= inherited.size || scopes.last.kind != text.lchop("end")
                        raise ArgumentError.new("Unmatched #{text} in #{path}")
                    end

                    scopes.pop
                    current = nil
                    scopeHeader = false
                else
                    if match = Patterns::Source.match(text)
                        source = match[1].gsub("$(SRCARCH)", @sourceArchitecture).gsub("$(HEADER_ARCH)", @sourceArchitecture)
                        readSource(relative: source, inherited: scopes, active: active)
                        current = nil
                        scopeHeader = false
                    elsif match = Patterns::SymbolDefinition.match(text)
                        current = Definition.new(match[1], scopes.flat_map { |scope| scope.conditions })
                        scopeHeader = false
                        entries = @definitions[current.name] ||= Array(Definition).new
                        entries << current
                    elsif current
                        readProperties(entry: current, text: text)
                    end
                end
            end

            active.delete(path)
        end

        # Joins backslash-continued Kconfig statements before parsing.
        # Example: "depends on A && \\" and "B" become one dependency.
        private def eachKconfigLine(path : String, &block : String ->)
            continued = ""

            File.each_line(path) do |line|
                if line.ends_with?('\\')
                    continued += line[0...-1] + " "
                else
                    yield continued + line
                    continued = ""
                end
            end

            if !continued.empty?
                yield continued
            end
        end

        # Extracts type and prompt visibility from a symbol declaration.
        # Example: 'tristate "USB driver" if USB' adds a prompt guarded by USB.
        private def readProperties(entry : Definition, text : String)
            prompt = nil

            if match = Patterns::Type.match(text)
                entry.kind = match[1]
                prompt = match[2]?
            elsif text.starts_with?("#{KconfigKeywords[:prompt]} ")
                prompt = text.lchop("#{KconfigKeywords[:prompt]} ").strip
            end

            if prompt && (match = Patterns::Prompt.match(prompt))
                entry.prompts << (match[1]? || "y")
            end
        end

    end

end
