module ISM
  class CommandLine
    getter registry = Component::Registry.new
  end

  class Software
    class Information
      def field(key)
        @resources[key]?.try(&.first?.try(&.strip))
      end

      def declarations(section)
        values = Hash(String, Hash(String, String)).new
        current = ""
        @resources[section]?.try &.each do |line|
          match = /^    (name|version|localVersion): ([\w.-]+)$/.match(line) || raise ArgumentError.new("Invalid #{section} for #{fullName}")
          key, value = match[1], match[2]
          if key == "name"
            current = value
            raise ArgumentError.new("Duplicate #{current}") if values.has_key?(current)
            values[current] = Hash(String, String).new
          else
            raise ArgumentError.new("Invalid #{key} for #{current}") if current.empty? || values[current].has_key?(key)
            if key == "localVersion"
              raise ArgumentError.new("Invalid kernel suffix") unless section == "COMPONENTS" && value.matches?(/\A-[\w.-]+\z/)
            else
              SemanticVersion.parse(value)
            end
            values[current][key] = value
          end
        end
        values
      end

      def validateDeclarations
        declarations("COMPONENTS")
        declarations("PROVIDES")
        {"MULTIPLEVERSIONS" => /\A(major|minor|full)\z/, "COLLECTCOMPONENTS" => /\Atrue\z/, "PORTCOMMIT" => /\A([a-f0-9]{40}|[a-f0-9]{64})\z/}.each do |key, pattern|
          next unless lines = @resources[key]?
          raise ArgumentError.new("Invalid #{key} for #{fullName}") unless lines.size == 1 && lines.first.strip.matches?(pattern)
        end
      end

      def slot
        case field("MULTIPLEVERSIONS")
        when "major" then version.split('.').first
        when "minor" then version.split('.')[0, 2].join('.')
        when "full"  then version
        else              ""
        end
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
      allowed << "TYPE" if kind == "Port"
      allowed.concat(%w(TYPE MINIMUM MAXIMUM CRITICAL REBOOT DEPENDENCIES SELECTION)) if kind == "Component"
      PatchInformation.readRegular(path: path).each_line do |line|
        next if line.blank?
        if line.starts_with?("    ") && !key.empty?
          raise ArgumentError.new("Repeated #{key} in #{path}") unless key == "DEPENDENCIES" || data[key].empty?
          data[key] << line.strip
        else
          raise ArgumentError.new("Invalid field #{line} in #{path}") if !allowed.includes?(line) || data.has_key?(line)
          key = line
          data[key] = [] of String
        end
      end
      unless data["NAME"]? == [expected] && expected.matches?(/\A[\w-]+\z/) && data.has_key?("DESCRIPTION") && data.values.none?(&.empty?)
        raise ArgumentError.new("Invalid #{kind} identity or description in #{path}")
      end
      if kind == "Port"
        raise ArgumentError.new("Invalid port type in #{path}") unless %w(Software Component Implementation).includes?(data["TYPE"].first)
      elsif kind == "Component"
        min = data["MINIMUM"].first.to_i
        max = data["MAXIMUM"].first
        raise ArgumentError.new("Invalid limits in #{path}") if min < 0 || (max != "unlimited" && max.to_i < Math.max(1, min))
        {"CRITICAL" => %w(true false), "REBOOT" => %w(required recommended), "SELECTION" => %w(manual automatic), "TYPE" => %w(C-Library Kernel Bootloader)}.each do |k, choices|
          raise ArgumentError.new("Invalid #{k} in #{path}") if data.has_key?(k) && !choices.includes?(data[k].first)
        end
        data["DEPENDENCIES"]?.try &.each do |entry|
          unless Software::Information::Parser::DependencyVersionWithOptionsFilter.matches?(entry) || Software::Information::Parser::AbstractReference.matches?(entry)
            raise ArgumentError.new("Invalid dependency in #{path}")
          end
        end
      end
      data
    end

    class Registry
      alias Package = Software::Information
      alias Dep = Software::Dependency
      getter definitions = Hash(String, Fields).new
      @providers = Hash(String, Array(Package)).new
      @selection = Hash(String, Array(String)).new
      @origins = Hash(String, String).new
      @architecture : String?
      @commits = Hash(String, String).new

      def scan(root, port)
        kind = Component.descriptor(root, port, "Port")["TYPE"].first
        if kind == "Software"
          @origins[port] = root
          return true
        end
        Dir.children(root).sort.each do |name|
          next if name.starts_with?(".") || name == Filename::Information
          folder = File.join(root, name)
          next unless Dir.exists?(folder)
          key = "#{kind}:#{name}"
          raise ArgumentError.new("Duplicate descriptor #{key}") if @definitions.keys.any? { |other| other.downcase == key.downcase }
          @definitions[key] = Component.descriptor(folder, name, kind)
        end
        false
      end

      def add(item : Package)
        {"COMPONENTS" => "Component", "PROVIDES" => "Implementation"}.each do |section, kind|
          item.declarations(section).each_key do |name|
            (@providers["#{kind}:#{name}"] ||= [] of Package) << item
          end
        end
      end

      def checkPlan(item : Package)
        Software::DependencyGraph.entries(item).each do |_, dep|
          next unless dep.port.starts_with?(':')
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
          next unless fields["CRITICAL"]? == ["true"]
          # No live replacement until the independent recovery transaction is available.
          if Ism.installedSoftwares.any? { |old| !old.passEnabled && old.declarations("COMPONENTS").has_key?(name) }
            raise ArgumentError.new("Protected replacement of #{name} requires critical upgrade recovery.")
          end
        end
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
        item.resources["PORTCOMMIT"] = ["    #{revision}"] if revision.matches?(/\A([a-f0-9]{40}|[a-f0-9]{64})\z/)
      end

      def path(key)
        File.join(Ism.settings.rootPath, Path::SettingsComponentsDirectory, "#{key.split(':').last}.inf")
      end

      def candidates(key)
        raise Software::ComponentCondition::Failure.new("Missing descriptor #{key}") unless @definitions.has_key?(key)
        @providers[key]? || [] of Package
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
      end

      def find(key, query)
        matches = candidates(key).select { |s| {s.name.downcase, s.fullName.downcase}.includes?(query.downcase) }.map(&.fullName).uniq
        raise ArgumentError.new("Unknown or ambiguous provider #{query} for #{key}") unless matches.size == 1
        matches.first
      end

      def active?(name, provider)
        key = "Component:#{name.split(':').last}"
        id = find(key, provider)
        validate(key)
        choices(key).includes?(id)
      end

      def labels(item)
        item.declarations("COMPONENTS").keys.select do |name|
          key = "Component:#{name}"
          @definitions.has_key?(key) && choices(key).includes?(item.fullName)
        end
      end

      def validate(key)
        selected = choices(key)
        fields = @definitions[key]
        max = fields["MAXIMUM"].first
        if selected.size < fields["MINIMUM"].first.to_i || (max != "unlimited" && selected.size > max.to_i)
          raise Software::ComponentCondition::Failure.new("Configure #{key} with ism system component before installation.")
        end
        selected.each { |id| find(key, id) }
      end

      def change(key, action, query)
        id = find(key, query)
        fields = @definitions[key]
        single = fields["MAXIMUM"] == ["1"]
        raise ArgumentError.new("Invalid selection operation for #{key}") if fields["SELECTION"]? == ["automatic"] || single != (action == "select")
        CLibrary.validate(Ism.installedSoftwares, fields["NAME"].first, id) if fields["TYPE"]? == ["C-Library"]
        nextSet = single ? [id] : action == "activate" ? choices(key) | [id] : choices(key) - [id]
        previous = choices(key)
        @selection[key] = nextSet
        begin
          validate(key)
        rescue failure
          @selection[key] = previous
          raise failure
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
      end

      def reboot(item : Package? = nil, release = "")
        return unless Ism.settings.rootPath == "/" && File.file?("/proc/sys/kernel/random/boot_id")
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
          File.delete?(file) if previous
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
      end

      def display(kind, query = nil, action = nil, provider = nil)
        keys = @definitions.keys.select { |key| key.starts_with?("#{kind}:") && (!query || key.downcase == "#{kind}:#{query}".downcase) }
        raise ArgumentError.new("Unknown #{kind} #{query}") if keys.empty? && query
        keys.sort.each do |key|
          change(key, action, provider) if action && provider
          puts "#{key.colorize(Core::Colour::Default::BrightMagenta)}  #{@definitions[key]["DESCRIPTION"].first}"
          candidates(key).map(&.fullName).uniq.sort.each do |id|
            puts "    #{id}#{kind == "Component" && choices(key).includes?(id) ? " (selected)" : ""}"
          end
        end
      end

      def collect
        result = [] of Dep
        @definitions.each do |key, fields|
          next unless key.starts_with?("Component:")
          validate(key)
          next if choices(key).empty?
          choices(key).each { |id| result << Package::Parser.parseDependencyDescriptor("#{id}>=0.0.0") }
          fields["DEPENDENCIES"]?.try &.each { |text| result.concat(expand([Package::Parser.parseDependencyDescriptor(text)])) }
        end
        result
      end

      def expand(entries : Array(Dep))
        return entries unless entries.any?(&.port.starts_with?(':'))
        entries.map do |dep|
          next dep unless dep.port.starts_with?(':')
          key = "#{dep.port.lchop(':')}:#{dep.name}"
          pool = candidates(key)
          component = dep.port == ":Component"
          if component
            raise Software::ComponentCondition::Failure.new("Ambiguous dependency #{key}") unless @definitions[key]["MAXIMUM"] == ["1"]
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
            groups = active unless active.empty?
            requested = groups.select { |id, _| Ism.requestedSoftwares.any? { |s| s.fullName == id } }
            groups = requested unless requested.empty?
            installed = groups.select { |id, _| Ism.installedSoftwares.any? { |s| s.fullName == id } }
            groups = installed unless installed.empty?
          end
          raise Software::ComponentCondition::Failure.new("No unique eligible provider for #{key} #{dep.versionDescriptor}") unless groups.size == 1
          versions = groups.values.first
          choice = versions.max_by { |s| SemanticVersion.parse(s.version) }
          requirement = versions.size == Ism.getAvailableSoftware(choice.fullName).versions.size && versions.none? { |s| s.declarations(section)[dep.name].has_key?("version") } ? dep.versionDescriptor : "=#{choice.version}"
          Dep.new(choice.port, choice.name, requirement, dep.options.dup)
        end
      end
    end
  end
end
