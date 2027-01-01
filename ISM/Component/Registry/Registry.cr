module ISM

  module Component

    class Registry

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

        if kind == "Catalogue"
          return false
        end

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
              @values[key] = Managed.catalogue(folder, role, fields, self)
            end
          end
        end
        false
      rescue ismFailure
        ISM::Error.propagate(ismFailure)
      end

      @storageProviders = Hash(String, Array(Package)).new

      def add(item : Package)
        item.declarations(section: Storage::Default::Section).each_key do |name|
          (@storageProviders[name] ||= [] of Package) << item
        end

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
          if (decl.has_key?("localVersion") || decl.has_key?(Core::KernelReader::Default::Embedding)) && (!item.isKernelSources || fields["TYPE"]? != ["Kernel"])
            raise ArgumentError.new("Invalid kernel provider setting in #{item.fullName}")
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
             ISM::Log.run(command: "git", args: ["-C", root, "status", "--porcelain", "--untracked-files=all"], output: status).success? &&
             status.size == 0 && ISM::Log.run(command: "git", args: ["-C", root, "rev-parse", "--verify", "HEAD"], output: output).success?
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
        File.join(Ism.hostSettings.targetPath, Path::SettingsComponentsDirectory, "#{key.split(':').last}.inf")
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

      private def matchesApi(api : String, requirement : String)
        version = SemanticVersion.parse(api)

        if requirement.empty?
          return true
        end

        requirement.split(Software::Versions::Default::Range).all? do |part|
          match = Software::Versions::Default::Bound.match(part) || raise ArgumentError.new(requirement)
          boundary = SemanticVersion.parse(match[2])

          case match[1]?
          when ">" then version > boundary
          when ">=" then version >= boundary
          when "<" then version < boundary
          when "<=" then version <= boundary
          else version == boundary
          end
        end
      rescue ismFailure
        ISM::Error.propagate(ismFailure)
      end

      def hidden?(key)
        @definitions[key]["HIDDEN"]? == ["true"]
      rescue failure
        ISM::Error.propagate(failure)
      end

      def choices(key)
        @selection[key] ||= begin
          file = path(key)

          if key == Storage::Default::FSKey
            selected = File.file?(file) ? File.read_lines(file).reject(&.blank?) : [] of String

            selected | Storage::Requirements.filesystems
          elsif hidden?(key: key)
            available = candidates(key).reject { |item| Ism.blocked?(item) }.map(&.fullName).uniq
            pinned = applied[key]?

            if available.size != 1 || (pinned && pinned != available)
              raise Software::ComponentCondition::Failure.new("Missing, changed or ambiguous hidden provider for #{key}")
            end

            available
          elsif File.file?(file)
            File.read_lines(file).reject(&.blank?)
          elsif key == Software::BuildRequirements::Default::Key
            @definitions[key][Default::InitialField].dup
          elsif @definitions[key]["SELECTION"]? == ["automatic"]
            available = candidates(key).reject { |s| Ism.blocked?(s) }.map(&.fullName).uniq

            if available.size > 1
              raise Software::ComponentCondition::Failure.new("Ambiguous dependency #{key}")
            end

            available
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

        if selected.empty? && fields["MINIMUM"].first.to_i > 0
          name = key.split(':').last
          reason = Default::MissingReason % name

          if key == Managed::Default::Architecture
            reason = Default::ArchitectureReason
          end
          raise RequiredChoice.new(reason, suggestion(key), Default::ChoiceRequired % name)
        end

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

        if fields[Default::MaximumField] == [Default::SingleMaximum]
          return SelectionMode::Single
        end

        SelectionMode::Multiple
      rescue ismFailure
        ISM::Error.propagate(ismFailure)
      end

      private def supportsDefault?(key)
        @definitions[key][Default::DefaultField]? == ["true"]
      rescue ismFailure
        ISM::Error.propagate(ismFailure)
      end

      private def acceptsDefault?(key)
        mode = selectionMode(key: key)

        mode.single? || (mode.multiple? && supportsDefault?(key: key))
      rescue ismFailure
        ISM::Error.propagate(ismFailure)
      end

      def change(key, action, query)
        if hidden?(key: key)
          raise ArgumentError.new("Component selection is managed internally")
        end

        id = find(key, query)
        fields = @definitions[key]
        mode = selectionMode(key)
        single = mode.single?
        name = key.split(':').last

        if mode.automatic?
          raise SelectionError.new(Default::AutomaticReason % name, Default::InspectSelection % name)
        end

        previous = choices(key)
        inspectAction = Default::InspectSelection % name
        minimum = fields["MINIMUM"].first.to_i
        maximum = fields[Default::MaximumField].first.to_i?

        case action
        when Default::Enable
          nextSet = single ? [id] : previous | [id]

          if maximum && nextSet.size > maximum
            raise SelectionError.new(Default::MaximumReason % {name, maximum}, inspectAction)
          end
        when Default::Disable
          unless previous.includes?(id)
            return false
          end

          nextSet = previous - [id]

          if nextSet.size < minimum
            raise SelectionError.new(Default::MinimumReason % {name, minimum}, inspectAction)
          end

          if supportsDefault?(key: key) && previous.first? == id && !nextSet.empty?
            raise SelectionError.new(Default::ChangeDefault % name, inspectAction)
          end
        when Default::SetDefault
          unless acceptsDefault?(key: key)
            raise SelectionError.new(Default::NoDefault % name, inspectAction)
          end

          nextSet = single ? [id] : [id] | previous

          if maximum && nextSet.size > maximum
            raise SelectionError.new(Default::MaximumReason % {name, maximum}, inspectAction)
          end
        else
          raise ArgumentError.new(Default::InvalidAction)
        end

        if nextSet == previous
          return false
        end

        saveSelection(key: key, previous: previous, nextSet: nextSet)
      rescue ismFailure
        ISM::Error.propagate(ismFailure)
      end

      private def saveSelection(key, previous, nextSet)
        fields = @definitions[key]

        if fields["TYPE"]? == ["C-Library"]
          nextSet.each do |id|
            CLibrary.validate(installed: Ism.installedSoftwares, name: fields["NAME"].first, id: id)
          end
        end

        if key == Storage::Default::FSKey && !(Storage::Requirements.filesystems - nextSet).empty?
          raise ArgumentError.new("The registered storage requires this filesystem")
        end

        @selection[key] = nextSet

        begin
          validate(key)
        rescue failure
          @selection[key] = previous
          raise failure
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
        unless Ism.hostSettings.targetPath == "/" && File.file?("/proc/sys/kernel/random/boot_id")
          return
        end

        boot = File.read("/proc/sys/kernel/random/boot_id").strip
        file = File.join(Ism.hostSettings.targetPath, Path::RuntimeDataDirectory, "reboot.inf")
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
          if key == Storage::Default::FSKey
            layers = Storage::Registry.read(target: Storage::Registry.root, name: Storage::Default::Layers)

            if Ism.planningRoot && (proposal = Storage::Registry.pending)
                _, layout = Storage::Transaction.inspectPlan(fields: proposal)
                layers = Storage::Requirements.layers(layout: layout)
            end
            requirements = choices(key).map { |name| Storage::Default::FS + name } + (layers.try(&.keys) || [] of String)

            requirements.each do |name|
              pool = (@storageProviders[name]? || [] of Package).select do |provider|
                provider.architectures.includes?(Ism.hostSettings.architecture) && !Ism.blocked?(provider)
              end

              unless pool.map(&.fullName).uniq.size == 1
                raise ArgumentError.new("Missing or ambiguous provider for #{name}")
              end

              provider = pool.max_by(&.versionRank)

              result << Package::Parser.parseDependencyDescriptor("#{provider.fullName}=#{provider.version}")
            end
          elsif !@values.has_key?(key)
            choices(key).each { |id| result << Package::Parser.parseDependencyDescriptor(descriptor: id) }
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

          eligible = pool.reject { |s| Ism.blocked?(s) || !s.architectures.includes?(@architecture ||= Ism.hostSettings.architecture) }.select do |s|
            if api = s.declarations(section)[dep.name]["version"]?
              matchesApi(api, dep.versionDescriptor)
            else
              !Software::DependencyGraph.matches(AvailableSoftware.new(s.port, s.name, [s]), dep.versionDescriptor).empty?
            end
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
          choice = versions.max_by { |s| s.versionRank }

          requirement = versions.size == Ism.getAvailableSoftware(choice.fullName).versions.size && versions.none? { |s| s.declarations(section)[dep.name].has_key?("version") } ? dep.versionDescriptor : "=#{choice.version}"
          Dep.new(choice.port, choice.name, requirement, dep.options.dup)
        end
      rescue ismFailure
        ISM::Error.propagate(ismFailure)
      end
    end
  end
end
