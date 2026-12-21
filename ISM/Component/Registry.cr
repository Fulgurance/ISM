module ISM
  class CommandLine
    getter registry = Component::Registry.new
  end

  class Software
    class Information
      def field(key)
        @resources[key]?.try(&.first?.try(&.strip))
      rescue ismFailure
        ISM::Error.propagate(ismFailure)
      end

      def declarations(section)
        values = Hash(String, Hash(String, String)).new
        current = ""

        @resources[section]?.try &.each do |line|
          match = /^    (name|version|localVersion): ([\w.-]+)$/.match(line) || raise ArgumentError.new("Invalid #{section} for #{fullName}")
          key, value = match[1], match[2]

          if key == "name"
            current = value

            if values.has_key?(current)
              raise ArgumentError.new("Duplicate #{current}")
            end
            values[current] = Hash(String, String).new
          else
            if current.empty? || values[current].has_key?(key)
              raise ArgumentError.new("Invalid #{key} for #{current}")
            end
            if key == "localVersion"
              unless section == "COMPONENTS" && value.matches?(/\A-[\w.-]+\z/)
                raise ArgumentError.new("Invalid kernel suffix")
              end
            else
              SemanticVersion.parse(value)
            end
            values[current][key] = value
          end
        end
        values
      rescue ismFailure
        ISM::Error.propagate(ismFailure)
      end

      def validateDeclarations
        if gen = @resources["LOCALEGENERATOR"]?
          unless gen == ["    localedef"] && declarations("COMPONENTS").has_key?("C-Library")
            raise ArgumentError.new("Invalid locale generator")
          end
        end
        Stripping.new(@resources["STRIPPING"]?)
        declarations("COMPONENTS")
        declarations("PROVIDES")
        {"MULTIPLEVERSIONS" => /\A(major|minor|full)\z/, "COLLECTCOMPONENTS" => /\Atrue\z/, "PORTCOMMIT" => /\A([a-f0-9]{40}|[a-f0-9]{64})\z/}.each do |key, pattern|
          unless lines = @resources[key]?
            next
          end
          unless lines.size == 1 && lines.first.strip.matches?(pattern)
            raise ArgumentError.new("Invalid #{key} for #{fullName}")
          end
        end
      rescue ismFailure
        ISM::Error.propagate(ismFailure)
      end

      def slot
        case field("MULTIPLEVERSIONS")
        when "major" then version.split('.').first
        when "minor" then version.split('.')[0, 2].join('.')
        when "full"  then version
        else              ""
        end
      rescue ismFailure
        ISM::Error.propagate(ismFailure)
      end
    end
  end

  module Component
    alias Fields = Hash(String, Array(String))

    def self.descriptor(root, expected, kind)
      path = File.join(root, Filename::Information)
      data = Fields.new
      key = ""
      allowed = %w(NAME DESCRIPTION)

      if kind == "Port"
        allowed << "TYPE"
      end
      if kind == "Component"
        allowed.concat(%w(TYPE MINIMUM MAXIMUM CRITICAL REBOOT DEPENDENCIES SELECTION FILES VALUES PROVIDEDENVIRONMENT))
      end
      PatchInformation.readRegular(path: path).each_line do |line|
        if line.blank?
          next
        end
        if line.starts_with?("    ") && !key.empty?
          unless %w(DEPENDENCIES FILES VALUES PROVIDEDENVIRONMENT).includes?(key) || data[key].empty?
            raise ArgumentError.new("Repeated #{key} in #{path}")
          end
          data[key] << line.strip
        else
          if !allowed.includes?(line) || data.has_key?(line)
            raise ArgumentError.new("Invalid field #{line} in #{path}")
          end
          key = line
          data[key] = [] of String
        end
      end
      unless data["NAME"]? == [expected] && expected.matches?(/\A[\w-]+\z/) && data.has_key?("DESCRIPTION") && data.values.none?(&.empty?)
        raise ArgumentError.new("Invalid #{kind} identity or description in #{path}")
      end
      if kind == "Port"
        unless %w(Software Component Implementation).includes?(data["TYPE"].first)
          raise ArgumentError.new("Invalid port type in #{path}")
        end
      elsif kind == "Component"
        min = data["MINIMUM"].first.to_i
        max = data["MAXIMUM"].first

        if min < 0 || (max != "unlimited" && max.to_i < Math.max(1, min))
          raise ArgumentError.new("Invalid limits in #{path}")
        end
        {"CRITICAL" => %w(true false), "REBOOT" => %w(required recommended), "SELECTION" => %w(manual automatic), "TYPE" => %w(C-Library Kernel Bootloader Architecture Language Timezone)}.each do |k, choices|
          if data.has_key?(k) && !choices.includes?(data[k].first)
            raise ArgumentError.new("Invalid #{k} in #{path}")
          end
        end
        role = data["TYPE"]?.try(&.first) || ""
        lines = data["PROVIDEDENVIRONMENT"]? || [] of String
        actual = Core::Environment.bindings(role, lines)

        if expectedBindings = Core::Environment::Default::Rules[role]?
          unless actual == expectedBindings
            raise ArgumentError.new("Missing required environment declarations in #{path}")
          end
        end
        if %w(Architecture Language Timezone).includes?(role)
          unless role == expected
            raise ArgumentError.new("Invalid component role #{role}")
          end
        end
        files = data["FILES"]? || [] of String

        unless files == Managed.files(role)
          raise ArgumentError.new("Invalid file authority for #{expected}")
        end
        data["DEPENDENCIES"]?.try &.each do |entry|
          unless Software::Information::Parser::DependencyVersionWithOptionsFilter.matches?(entry) || Software::Information::Parser::AbstractReference.matches?(entry)
            raise ArgumentError.new("Invalid dependency in #{path}")
          end
        end
      end
      data
    rescue ismFailure
      ISM::Error.propagate(ismFailure)
    end

    class Registry
      module Default
        ComponentKind = "Component"
        Automatic = "automatic"
        SelectionField = "SELECTION"
        MaximumField = "MAXIMUM"
        SingleMaximum = "1"
        Select = "select"
        Activate = "activate"
        Deactivate = "deactivate"
        AlreadySelected = "    %s is already set to %s."
        AlreadyActive = "    %s is already active in %s."
        AlreadyInactive = "    %s is already inactive in %s."
        SelectAnotherLanguage = "Select another default language first"
        Actions = "    Actions     "
        MultipleActions = "activate, deactivate"
        LocaleActions = "select, activate, deactivate"
        AutomaticActions = "managed automatically"
        SingleReason = "%s accepts one selection at a time."
        MultipleReason = "%s accepts multiple selections."
        AutomaticReason = "ISM manages %s automatically."
        ReplaceSelection = "ism component %s select %s"
        AddSelection = "ism component %s activate %s"
        InspectSelection = "ism component %s show"
        InvalidAction = "Invalid component action"
      end

      private enum SelectionMode
        Automatic
        Locale
        Single
        Multiple
      end

      class SelectionError < ArgumentError
        getter action : String

        def initialize(reason : String, @action : String)
          super(reason)
        end
      end

      alias Package = Software::Information
      alias Dep = Software::Dependency
      getter definitions = Hash(String, Fields).new
      @providers = Hash(String, Array(Package)).new
      @selection = Hash(String, Array(String)).new
      @origins = Hash(String, String).new
      @architecture : String?
      @commits = Hash(String, String).new

      @bindings = Hash(String, Tuple(String, String, String)).new
      @values = Hash(String, Array(String)).new

      def environmentOwner(name)
        @bindings[name]?.try(&.first)
      rescue ismFailure
        ISM::Error.propagate(ismFailure)
      end

      def environment(scope, flags = "")
        result = Hash(String, String).new

        @bindings.each do |name, (key, kind, value)|
          unless scope == kind && !choices(key).empty?
            next
          end
          result[name] = case value
                         when "${selection}" then choices(key).first
                         when "${buildOptions}" then flags
                         else value
                         end
        end
        result
      rescue ismFailure
        ISM::Error.propagate(ismFailure)
      end

      def scan(root, port)
        kind = Component.descriptor(root, port, "Port")["TYPE"].first

        if kind == "Software"
          @origins[port] = root
          return true
        end
        Dir.children(root).sort.each do |name|
          if name.starts_with?(".") || name == Filename::Information
            next
          end
          folder = File.join(root, name)

          unless Dir.exists?(folder)
            next
          end
          key = "#{kind}:#{name}"

          if @definitions.keys.any? { |other| other.downcase == key.downcase }
            raise ArgumentError.new("Duplicate descriptor #{key}")
          end
          fields = @definitions[key] = Component.descriptor(folder, name, kind)

          if role = fields["TYPE"]?.try(&.first)
            if lines = fields["PROVIDEDENVIRONMENT"]?
              Core::Environment.bindings(role, lines).each do |variable, (scope, value)|
                if @bindings.has_key?(variable)
                  raise ArgumentError.new("Duplicate environment owner for #{variable}")
                end
                @bindings[variable] = {key, scope, value}
              end
            end
            if Managed.value?(role)
              @values[key] = Managed.catalogue(folder, role, fields)
            end
          end
        end
        false
      rescue ismFailure
        ISM::Error.propagate(ismFailure)
      end

      def add(item : Package)
        {"COMPONENTS" => "Component", "PROVIDES" => "Implementation"}.each do |section, kind|
          item.declarations(section).each_key do |name|
            (@providers["#{kind}:#{name}"] ||= [] of Package) << item
          end
        end
      rescue ismFailure
        ISM::Error.propagate(ismFailure)
      end

      def checkPlan(item : Package)
        Software::DependencyGraph.entries(item).each do |_, dep|
          unless dep.port.starts_with?(':')
            next
          end
          key = "#{dep.port.lchop(':')}:#{dep.name}"
          candidates(key)
          if dep.port == ":Component" && @definitions[key]["MAXIMUM"] != ["1"]
            raise ArgumentError.new("Ambiguous dependency #{key} in #{item.fullName}")
          end
        end
        item.declarations("PROVIDES").each_key { |name| candidates("Implementation:#{name}") }
        item.declarations("COMPONENTS").each do |name, decl|
          key = "Component:#{name}"
          candidates(key)
          fields = @definitions[key]

          if fields["TYPE"]? == ["Kernel"] && !item.isKernelSources
            raise ArgumentError.new("Kernel providers must use KernelSourcesSoftware")
          end
          if decl.has_key?("localVersion") && (!item.isKernelSources || fields["TYPE"]? != ["Kernel"])
            raise ArgumentError.new("Invalid localVersion in #{item.fullName}")
          end
          if fields["TYPE"]? == ["C-Library"] && !choices(key).includes?(item.fullName)
            raise ArgumentError.new("Select #{item.fullName} as #{name} before installation.")
          end
          unless fields["CRITICAL"]? == ["true"]
            next
          end
          # No live replacement until the independent recovery transaction is available.
          if Ism.installedSoftwares.any? { |old| !old.passEnabled && old.declarations("COMPONENTS").has_key?(name) }
            raise ArgumentError.new("Protected replacement of #{name} requires critical upgrade recovery.")
          end
        end
      rescue ismFailure
        ISM::Error.propagate(ismFailure)
      end

      def record(item : Package)
        root = @origins[item.port]
        target = File.join(File.dirname(File.dirname(File.dirname(item.installedFilePath))), Filename::Information)
        Dir.mkdir_p(File.dirname(target))
        File.tempfile("port", dir: File.dirname(target)) do |file|
          file.print PatchInformation.readRegular(path: File.join(root, Filename::Information))
          file.close
          File.chmod(file.path, 0o644)
          File.rename(file.path, target)
        end
        revision = @commits[item.port] ||= begin
          output = IO::Memory.new
          status = IO::Memory.new

          if Dir.exists?(File.join(root, ".git")) &&
             Process.run("git", ["-C", root, "status", "--porcelain", "--untracked-files=all"], output: status).success? &&
             status.size == 0 && Process.run("git", ["-C", root, "rev-parse", "--verify", "HEAD"], output: output).success?
            output.to_s.strip
          else
            ""
          end
        end
        if revision.matches?(/\A([a-f0-9]{40}|[a-f0-9]{64})\z/)
          item.resources["PORTCOMMIT"] = ["    #{revision}"]
        end
      rescue ismFailure
        ISM::Error.propagate(ismFailure)
      end

      def path(key)
        File.join(Ism.settings.rootPath, Path::SettingsComponentsDirectory, "#{key.split(':').last}.inf")
      rescue ismFailure
        ISM::Error.propagate(ismFailure)
      end

      def candidates(key)
        unless @definitions.has_key?(key)
          raise Software::ComponentCondition::Failure.new("Missing descriptor #{key}")
        end
        @providers[key]? || [] of Package
      rescue ismFailure
        ISM::Error.propagate(ismFailure)
      end

      def choices(key)
        @selection[key] ||= begin
          file = path(key)

          if File.file?(file)
            File.read_lines(file).reject(&.blank?)
          elsif @definitions[key]["SELECTION"]? == ["automatic"]
            candidates(key).reject { |s| Ism.blocked?(s) }.max_by? { |s| SemanticVersion.parse(s.version) }.try { |s| [s.fullName] } || [] of String
          else
            [] of String
          end
        end
      rescue ismFailure
        ISM::Error.propagate(ismFailure)
      end

      def find(key, query)
        if list = @values[key]?
          return list.find { |id| id.downcase == query.downcase } || raise ArgumentError.new("Unknown selection #{query} for #{key}")
        end
        matches = candidates(key).select { |s| {s.name.downcase, s.fullName.downcase}.includes?(query.downcase) }.map(&.fullName).uniq

        unless matches.size == 1
          raise ArgumentError.new("Unknown or ambiguous provider #{query} for #{key}")
        end
        matches.first
      rescue ismFailure
        ISM::Error.propagate(ismFailure)
      end

      def active?(name, provider)
        key = "Component:#{name.split(':').last}"
        id = find(key, provider)
        validate(key)
        choices(key).includes?(id)
      rescue ismFailure
        ISM::Error.propagate(ismFailure)
      end

      def labels(item)
        item.declarations("COMPONENTS").keys.select do |name|
          key = "Component:#{name}"
          @definitions.has_key?(key) && choices(key).includes?(item.fullName)
        end
      rescue ismFailure
        ISM::Error.propagate(ismFailure)
      end

      def validate(key)
        candidates(key)
        selected = choices(key)
        fields = @definitions[key]
        max = fields["MAXIMUM"].first

        if selected.size < fields["MINIMUM"].first.to_i || (max != "unlimited" && selected.size > max.to_i)
          raise Software::ComponentCondition::Failure.new("Configure #{key} with ism component before installation.")
        end
        selected.each { |id| 
          unless find(key, id) == id
            raise ArgumentError.new("Invalid selection #{id}")
          end
         }
      rescue ismFailure
        ISM::Error.propagate(ismFailure)
      end

      private def selectionMode(key) : SelectionMode
        fields = @definitions[key]

        if fields[Default::SelectionField]? == [Default::Automatic]
          return SelectionMode::Automatic
        end

        if key == Managed::Default::Language && @values.has_key?(key)
          return SelectionMode::Locale
        end

        if fields[Default::MaximumField] == [Default::SingleMaximum]
          return SelectionMode::Single
        end

        SelectionMode::Multiple
      rescue ismFailure
        ISM::Error.propagate(ismFailure)
      end

      private def selectionActions(key) : String
        case selectionMode(key)
        in .automatic? then Default::AutomaticActions
        in .locale? then Default::LocaleActions
        in .single? then Default::Select
        in .multiple? then Default::MultipleActions
        end
      rescue ismFailure
        ISM::Error.propagate(ismFailure)
      end

      def change(key, action, query)
        id = find(key, query)
        fields = @definitions[key]
        mode = selectionMode(key)
        single = mode.single?
        language = mode.locale?
        name = key.split(':').last

        if mode.automatic?
          raise SelectionError.new(Default::AutomaticReason % name, Default::InspectSelection % name)
        end

        if single && action != Default::Select
          correction = Default::InspectSelection % name

          if action == Default::Activate
            correction = Default::ReplaceSelection % {name, query}
          end

          raise SelectionError.new(Default::SingleReason % name, correction)
        end

        if mode.multiple? && action == Default::Select
          raise SelectionError.new(Default::MultipleReason % name, Default::AddSelection % {name, query})
        end

        previous = choices(key)

        if language && action == Default::Deactivate && previous.first? == id
          raise ArgumentError.new(Default::SelectAnotherLanguage)
        end

        if fields["TYPE"]? == ["C-Library"]
          CLibrary.validate(Ism.installedSoftwares, fields["NAME"].first, id)
        end

        if single
          nextSet = [id]
        elsif language && action == Default::Select
          nextSet = [id] | previous
        elsif action == Default::Activate
          nextSet = previous | [id]
        else
          nextSet = previous - [id]
        end

        @selection[key] = nextSet

        begin
          validate(key)
        rescue failure
          @selection[key] = previous
          raise failure
        end

        if nextSet == previous
          component = name.colorize(Core::Colour::Default::BrightMagenta)
          value = id.colorize(Core::Colour::Default::Green)

          case action
          when Default::Select
            puts Default::AlreadySelected % {component, value}
          when Default::Activate
            puts Default::AlreadyActive % {value, component}
          when Default::Deactivate
            puts Default::AlreadyInactive % {value, component}
          end

          return false
        end

        kernel = fields["TYPE"]? == ["Kernel"]

        if kernel && Ism.installedSoftwares.any? { |s| s.fullName == id && s.isKernelSources }
          Ism.selectKernelSources(id)
        elsif kernel
          File.delete?(CommandLine::KernelSettings.path)
        end
        file = path(key)
        Dir.mkdir_p(File.dirname(file))
        File.tempfile("selection", dir: File.dirname(file)) do |tmp|
          nextSet.each { |entry| tmp.puts entry }
          tmp.close
          File.chmod(tmp.path, 0o644)
          File.rename(tmp.path, file)
        end

        true
      rescue ismFailure
        ISM::Error.propagate(ismFailure)
      end

      def reboot(item : Package? = nil, release = "")
        unless Ism.settings.rootPath == "/" && File.file?("/proc/sys/kernel/random/boot_id")
          return
        end
        boot = File.read("/proc/sys/kernel/random/boot_id").strip
        file = File.join(Ism.settings.rootPath, Path::RuntimeDataDirectory, "reboot.inf")
        records = File.file?(file) ? File.read_lines(file) : [] of String
        previous = records.shift?

        if previous != boot
          running = File.read("/proc/sys/kernel/osrelease").strip
          records.reject! { |line| line.split(' ').size < 3 || line.ends_with?(" #{running}") }
        end
        if item
          unless release.empty?
            records.reject! { |line| line.split(' ').size == 3 }
          end
          labels(item).each do |name|
            if level = @definitions["Component:#{name}"]["REBOOT"]?.try(&.first)
              records << "#{level} #{item.fullVersionName} #{release}".strip
            end
          end
        end
        if records.empty?
          if previous
            File.delete?(file)
          end
          return
        end
        if item || previous != boot
          File.tempfile("reboot", dir: File.dirname(file)) do |tmp|
            tmp.puts boot
            records.uniq.each { |line| tmp.puts line }
            tmp.close
            File.rename(tmp.path, file)
          end
        end
        level = records.any?(&.starts_with?("required ")) ? "required" : "recommended"
        Core::Notification.kernelResolutionMessage(message: "System restart #{level} for #{records.map { |line| line.split(' ')[1] }.uniq.join(", ")}")
      rescue ismFailure
        ISM::Error.propagate(ismFailure)
      end

      def display(kind, query = nil, action = nil, provider = nil)
        keys = @definitions.keys.select { |key| key.starts_with?("#{kind}:") && (!query || key.downcase == "#{kind}:#{query}".downcase) }

        if keys.empty? && query
          raise ArgumentError.new("Unknown #{kind} #{query}")
        end
        keys.sort.each do |key|
          if action && provider
            unless change(key, action, provider)
              next
            end
          end

          puts "#{key.colorize(Core::Colour::Default::BrightMagenta)}  #{@definitions[key]["DESCRIPTION"].first}"

          if kind == Default::ComponentKind && !action
            puts Default::Actions + selectionActions(key).colorize(Core::Colour::Default::BrightMagenta).to_s
          end

          if values = @values[key]?
            if key == Managed::Default::Language
              puts "    Default     #{choices(key).first?}"
              if choices(key).size > 1
                puts "    Additional  #{choices(key).skip(1).join(", ")}"
              end
            else
              puts "    Selected    #{choices(key).join(", ")}"
            end
            if key == Managed::Default::Architecture
              puts "    ABI         64Bits"
            end
            if query && !action
              if key == Managed::Default::Language && !localeGenerator?
                values = ["C.UTF-8"]
              end
              puts "    Available   #{values.join(", ")}"
            end
            next
          end
          candidates(key).map(&.fullName).uniq.sort.each do |id|
            puts "    #{id}#{kind == "Component" && choices(key).includes?(id) ? " (selected)" : ""}"
          end
        end
      rescue ismFailure
        ISM::Error.propagate(ismFailure)
      end

      def collect
        validateValues
        result = [] of Dep

        @definitions.each do |key, fields|
          unless key.starts_with?("Component:")
            next
          end
          validate(key)
          if choices(key).empty?
            next
          end
          unless @values.has_key?(key)
            choices(key).each { |id| result << Package::Parser.parseDependencyDescriptor("#{id}>=0.0.0") }
          end
          fields["DEPENDENCIES"]?.try &.each { |text| result.concat(expand([Package::Parser.parseDependencyDescriptor(text)])) }
        end
        result
      rescue ismFailure
        ISM::Error.propagate(ismFailure)
      end

      def expand(entries : Array(Dep))
        unless entries.any?(&.port.starts_with?(':'))
          return entries
        end
        entries.map do |dep|
          unless dep.port.starts_with?(':')
            next dep
          end
          key = "#{dep.port.lchop(':')}:#{dep.name}"
          pool = candidates(key)
          component = dep.port == ":Component"

          if component
            unless @definitions[key]["MAXIMUM"] == ["1"]
              raise Software::ComponentCondition::Failure.new("Ambiguous dependency #{key}")
            end
            validate(key)
            pool = pool.select { |s| choices(key).includes?(s.fullName) }
          end
          section = component ? "COMPONENTS" : "PROVIDES"

          eligible = pool.reject { |s| Ism.blocked?(s) || !s.architectures.includes?(@architecture ||= Ism.settings.systemTargetArchitecture) }.select do |s|
            version = s.declarations(section)[dep.name]["version"]? || s.version
            probe = Package.new(version: version)
            !Software::DependencyGraph.matches(AvailableSoftware.new(s.port, s.name, [probe]), dep.versionDescriptor).empty?
          end
          groups = eligible.group_by(&.fullName)

          unless component
            groups.reject! { |_, versions| versions.first.declarations("COMPONENTS").keys.any? { |n| @definitions["Component:#{n}"]?.try { |fields| fields["TYPE"]? } == ["C-Library"] && !choices("Component:#{n}").includes?(versions.first.fullName) } }
            # Prefer the release actually exporting UAPI files across installed variants.
            exported = Ism.installedSoftwares.find { |s| s.ownsKernelHeaders && groups[s.fullName]?.try { |items| items.any? { |item| item.version == s.version && item.isKernelSources } } }

            if exported
              groups = groups.select { |id, _| id == exported.fullName }
              groups[exported.fullName] = groups[exported.fullName].select { |s| s.version == exported.version }
            end
            active = groups.select { |_, versions| !labels(versions.first).empty? }

            unless active.empty?
              groups = active
            end
            requested = groups.select { |id, _| Ism.requestedSoftwares.any? { |s| s.fullName == id } }

            unless requested.empty?
              groups = requested
            end
            installed = groups.select { |id, _| Ism.installedSoftwares.any? { |s| s.fullName == id } }

            unless installed.empty?
              groups = installed
            end
          end
          unless groups.size == 1
            raise Software::ComponentCondition::Failure.new("No unique eligible provider for #{key} #{dep.versionDescriptor}")
          end
          versions = groups.values.first
          choice = versions.max_by { |s| SemanticVersion.parse(s.version) }
          requirement = versions.size == Ism.getAvailableSoftware(choice.fullName).versions.size && versions.none? { |s| s.declarations(section)[dep.name].has_key?("version") } ? dep.versionDescriptor : "=#{choice.version}"
          Dep.new(choice.port, choice.name, requirement, dep.options.dup)
        end
      rescue ismFailure
        ISM::Error.propagate(ismFailure)
      end
    end
  end
end
