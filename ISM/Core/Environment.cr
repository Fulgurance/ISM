module ISM
  module Core::Environment
    module Default
      Flags = %w(CFLAGS CXXFLAGS)
      # A descriptor can bind only a known role to a validated value. It cannot
      # introduce shell fragments, loader settings, arbitrary paths or commands.
      Rules = {
        "Language"     => {"LANG" => {"system", "${selection}"}, "LC_ALL" => {"build", "C"}},
        "Architecture" => {"CFLAGS" => {"build", "${buildOptions}"}, "CXXFLAGS" => {"build", "${buildOptions}"}},
      }

      Invalid = "Invalid or unauthorised PROVIDEDENVIRONMENT for %s"
      Build   = "build"
      Keys    = %w(name value operation scope)
    end

    def self.bindings(role : String, lines : Array(String))
      result = Hash(String, Tuple(String, String)).new

      lines.each_slice(4) do |group|
        invalid = ArgumentError.new(Core::Environment::Default::Invalid % role)

        unless group.size == 4
          raise invalid
        end
        Core::Environment::Default::Keys.each_with_index do |key, i|
          unless group[i].starts_with?("#{key}: ")
            raise invalid
          end
        end
        name = group[0].lchop("name: ")
        pair = {group[3].lchop("scope: "), group[1].lchop("value: ")}

        unless group[2] == "operation: set" && Default::Rules[role]?.try(&.[name]?) == pair && !result.has_key?(name)
          raise invalid
        end
        result[name] = pair
      end
      result
    rescue ismFailure
      ISM::Error.propagate(ismFailure)
    end
  end

  class CommandLine
    def crossContext?
      @settings.rootPath != File::SEPARATOR_STRING && SystemInformation.loadConfiguration(
        path: targetSystemInformationFilePath, createMissing: false).handleChroot
    rescue ismFailure
      ISM::Error.propagate(ismFailure)
    end

    def effectiveMakeOptions
      if crossContext?
        @settings.chrootMakeOptions
      else
        @settings.makeOptions
      end
    rescue ismFailure
      ISM::Error.propagate(ismFailure)
    end

    def effectiveBuildOptions
      if crossContext?
        @settings.chrootBuildOptions
      else
        @settings.buildOptions
      end
    rescue ismFailure
      ISM::Error.propagate(ismFailure)
    end

    def commandEnvironment(*, explicit)
      values = explicit.dup

      Core::Environment::Default::Flags.each do |name|
        unless @buildVariables.has_key?(name)
          values[name] ||= effectiveBuildOptions
        end
      end

      values
    rescue ismFailure
      ISM::Error.propagate(ismFailure)
    end

    def effectiveEnvironment(software)
      baseBuildEnvironment.merge(buildOverrides(software: software))
    rescue ismFailure
      ISM::Error.propagate(ismFailure)
    end

    def baseBuildEnvironment
      flags = effectiveBuildOptions
      result = @registry.environment(scope: Core::Environment::Default::Build, flags: flags)
      Core::Environment::Default::Flags.each { |key| result[key] ||= flags }
      result.merge!(globalBuild)
    rescue ismFailure
      ISM::Error.propagate(ismFailure)
    end
  end
end

module ISM::Core::Environment
    module Default
        Name = "ISM Environment"
        LoginProfile = "/profile"
        Scripts = "*.sh"
        ProviderInUse = "Reset %s before uninstalling its selected provider"
        Preferences = "Environment.inf"
        Profile = "/etc/profile.d/ism.sh"
        Marker = "Login.sha256"
        Changed = "Review administrator changes to %s before updating the environment"
        Conflict = "Multiple providers for %s. Select an installed value with ism environment set"
        Missing = "The selected provider for %s is unavailable. Run ism environment reset %s"
        InvalidChoice = "Choose an installed system directory or a permitted compiler flag"
        AllowedFlags = /\A-(?:O[0123sg]|pipe|g[0-3]?|f(?:no-)?omit-frame-pointer|march=(?:native|x86-64(?:-v[234])?))(?: -(?:O[0123sg]|pipe|g[0-3]?|f(?:no-)?omit-frame-pointer|march=(?:native|x86-64(?:-v[234])?)))*\z/
        Export = "export %s='%s'\n"
        Append = "pathappend '%s'\n"
        Administrator = "User"
        Component = "Component"
        Pending = "Build settings changed for %d installed packages"
        Empty = "Unset"
    end

    alias Declaration = ISM::Software::ProvidedEnvironmentVariable::Default
    alias Providers = Array(ISM::Software::Information)
    alias Values = Hash(String, String)

    def self.settingsPath(root)
        File.join(root, ISM::Path::PlanDirectory, Default::Preferences)
    rescue ismFailure
        ISM::Error.propagate(ismFailure)
    end

    def self.validate(name, value)
        if Default::Flags.includes?(name)
            unless Default::AllowedFlags.matches?(value)
                raise ArgumentError.new(Default::InvalidChoice)
            end
        elsif !Declaration::Directories.includes?(name) || !Declaration::SafePath.matches?(value) ||
              value.split('/').any? { |part| part == "." || part == ".." }
            raise ArgumentError.new(Default::InvalidChoice)
        end
    rescue ismFailure
        ISM::Error.propagate(ismFailure)
    end

    def self.preferences(root)
        path = settingsPath(root: root)
        values = Values.new

        if File.exists?(path)
            ISM::PatchInformation.readRegular(path).each_line do |line|
                name, _, value = line.partition('=')
                validate(name: name, value: value)

                if values.has_key?(name)
                    raise ArgumentError.new(Default::InvalidChoice)
                end
                values[name] = value
            end
        end
        values
    rescue ismFailure
        ISM::Error.propagate(ismFailure)
    end

    class Resolution
        getter values = Values.new
        getter origins = Values.new
        getter paths = Values.new

        def initialize
        end

        def resolve(providers : Providers, scope : String, preferences : Values, root : String, verify : Bool)
            candidates = providers.reject(&.passEnabled).select { |item| item.providedEnvironment.any? { |v| v.scope == scope } }
            groups = candidates.group_by(&.fullName)

            groups.keys.sort.each do |identity|
                versions = groups[identity]
                preferred = versions.select do |item|
                    item.providedEnvironment.any? do |v|
                        v.scope == scope && preferences[v.name]? == v.expand(software: item)
                    end
                end
                selected = (preferred.empty? ? versions : preferred).max_by { |item| SemanticVersion.parse(item.version) }
                check = ISM::Core::BuildEnvironment.new

                selected.providedEnvironment.each do |v|
                    unless v.scope == scope
                        next
                    end

                    path = v.expand(software: selected)
                    check.entries << ISM::Core::BuildEnvironment::Entry.new(scope: scope, provider: selected.fullVersionName,
                        name: v.name, operation: v.operation, path: path)

                    if v.name == Declaration::PathName
                        @paths[path] = selected.fullVersionName
                        next
                    end

                    if selectedValue = preferences[v.name]?
                        if selectedValue != path
                            next
                        end
                    end

                    if v.operation == Declaration::Set
                        if @values.has_key?(v.name) && @values[v.name] != path
                            raise ArgumentError.new(Default::Conflict % v.name)
                        end
                        @values[v.name] = path
                    else
                        list = @values.fetch(v.name, String.new).split(':', remove_empty: true)

                        if v.operation == Declaration::Prepend
                            list.unshift(path)
                        else
                            list << path
                        end
                        @values[v.name] = list.uniq.join(':')
                    end
                    @origins[v.name] = selected.fullVersionName
                end

                if verify
                    check.verify(provider: selected, root: root, chroot: true)
                end
            end

            preferences.each do |name, value|
                if scope == Default::Build && Default::Flags.includes?(name)
                    @values[name] = value
                    @origins[name] = Default::Administrator
                elsif scope == Declaration::System && Declaration::Directories.includes?(name) && @values[name]? != value
                    raise ArgumentError.new(Default::Missing % {name, name})
                end
            end
            self
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        def render
            String.build do |io|
                @values.keys.sort.each do |name|
                    unless Declaration::Directories.includes?(name) && Declaration::SafePath.matches?(@values[name])
                        raise ArgumentError.new(Default::InvalidChoice)
                    end
                    io << Default::Export % {name, @values[name]}
                end
                @paths.each_key { |path| io << Default::Append % path }
            end
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end
    end

    def self.publish(root, providers, choices)
        profile = File.join(root, Default::Profile)
        marker = File.join(root, ISM::Path::PlanDirectory, Default::Marker)
        content = Resolution.new.resolve(providers: providers, scope: Declaration::System, preferences: choices, root: root, verify: true).render

        if File.symlink?(profile) || File.symlink?(marker)
            raise ArgumentError.new(Default::Changed % Default::Profile)
        end

        if content.empty? && !File.exists?(marker)
            return
        end

        current = File.info?(profile, follow_symlinks: false)
        previous = File.exists?(marker) ? ISM::PatchInformation.readRegular(marker) : nil

        if current
            unless current.file? && previous && File.realpath(profile) == profile &&
                   Digest::SHA256.new.file(profile).hexfinal == previous
                raise ArgumentError.new(Default::Changed % Default::Profile)
            end

            if previous == Digest::SHA256.hexdigest(content)
                return
            end
        elsif previous
            raise ArgumentError.new(Default::Changed % Default::Profile)
        end

        if content.empty?
            File.delete(profile)
            File.delete(marker)
        else
            ISM::Component::Managed.atomic(path: profile, content: content)
            ISM::Component::Managed.atomic(path: marker, content: Digest::SHA256.hexdigest(content))
        end
    rescue ismFailure
        ISM::Error.propagate(ismFailure)
    end
end

class ISM::CommandLine
    @environmentPreferences : Hash(String, String)?
    @globalBuild : Hash(String, String)?

    def environmentPreferences
        @environmentPreferences ||= Core::Environment.preferences(root: File.realpath(@settings.rootPath))
    rescue ismFailure
        ISM::Error.propagate(ismFailure)
    end

    def globalBuild
        @globalBuild ||= Core::Environment::Resolution.new.resolve(providers: @installedSoftwares,
            scope: Core::Environment::Default::Build, preferences: environmentPreferences,
            root: @settings.rootPath, verify: true).values
    rescue ismFailure
        ISM::Error.propagate(ismFailure)
    end

    def refreshEnvironment(choices = environmentPreferences)
        @globalBuild = nil
        root = File.realpath(@settings.rootPath)

        Core::Security.runAsSuperUser(propagate: true) do
            Core::Environment.publish(root: root, providers: @installedSoftwares, choices: choices)
        end
    rescue ismFailure
        ISM::Error.propagate(ismFailure)
    end
end
