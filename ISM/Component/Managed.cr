module ISM::Component
  module Managed
    module Default
      LocaleSuffix     = ".UTF-8"
      UTF8             = "UTF-8"
      Encoding         = "-f"
      Input            = "-i"
      NoArchive        = "--no-archive"
      LanguageVariable = "LANG"
      SystemScope      = "system"
      Generator        = "localedef"
      GeneratorField   = "LOCALEGENERATOR"
      Library          = "Component:C-Library"
      LocaleCategory   = "LC_CTYPE"
      LocaleOverride   = /\A[ \t]*(?:export[ \t]+)?LC_ALL[ \t]*=/
      OverrideError    = "Resolve the global LC_ALL override in %s before applying Language"
      LocaleFile       = "/etc/locale.conf"
      TimeFile         = "/etc/localtime"
      ZoneDirectory    = "usr/share/zoneinfo"
      Language         = "Component:Language"
      Timezone         = "Component:Timezone"
      Architecture     = "Component:Architecture"
      Supported        = {Language => LocaleFile, Timezone => TimeFile}

      ZoneCatalogue     = "Timezones.inf"
      LocaleCatalogue   = "Locales.inf"
      Record            = "InstalledFiles.inf"
      Directory         = "components"
      PlanPrefix        = "plan-"
      TimezoneMagic     = "TZif"
      LocaleTool        = "/usr/bin/localedef"
      LocaleDirectory   = "usr/lib/locale"
      DefaultLocale     = "C.UTF-8"
      Target            = "x86_64"
      LanguageRole      = "Language"
      ArchitectureRole  = "Architecture"
      TimezoneRole      = "Timezone"
      Catalogues        = {LanguageRole => LocaleCatalogue, TimezoneRole => ZoneCatalogue}
      Roles             = [ArchitectureRole, LanguageRole, TimezoneRole]
      ZonePattern       = /\A[A-Za-z0-9_+-]+(\/[A-Za-z0-9_+-]+)*\z/
      LocalePattern     = /\A[a-zA-Z0-9_]+\.UTF-8(@[a-zA-Z0-9]+)?\z/
      LocaleEnvironment = {"LC_ALL" => "C"}
      TimezoneInvalid   = "Invalid timezone catalogue"
      LocaleInvalid     = "Invalid locale catalogue"
      InvalidTarget     = "Only 64Bits is supported for X86"
      NoGenerator       = "The selected C library has no locale generator. Select C-UTF-8."
      LocaleVerify      = "Language verification failed"
      ZoneVerify        = "Timezone verification failed"
    end

    def self.files(role)
      Default::Supported["Component:#{role}"]?.try { |path| [path] } || [] of String
    rescue ismFailure
      ISM::Error.propagate(ismFailure)
    end

    def self.value?(role)
      Default::Roles.includes?(role)
    rescue ismFailure
      ISM::Error.propagate(ismFailure)
    end

    def self.catalogue(folder, role, fields, registry = nil)
      case role
      when Managed::Default::ArchitectureRole
        unless fields["VALUES"]? == ["X86"]
          raise ArgumentError.new("Expected X86")
        end
        ["X86"]
      when Managed::Default::LanguageRole
        lines = PatchInformation.readRegular(File.join(folder, Managed::Default::LocaleCatalogue)).lines

        unless lines.shift? == "LOCALES"
          raise ArgumentError.new(Managed::Default::LocaleInvalid)
        end
        result = [Managed::Default::DefaultLocale]

        lines.each_slice(4) do |group|
          name = group.first.lchop("    name: ")

          unless group.size == 4 && group.first.starts_with?("    name: ") && name.matches?(Managed::Default::LocalePattern) &&
                 group[1].starts_with?("    language: ") && group[2].starts_with?("    territory: ") && group[3].starts_with?("    releases: ")
            raise ArgumentError.new("Invalid locale #{name}")
          end
          result << name
        end
        registry.try(&.localeNames(lines))
        result.uniq
      else
        lines = PatchInformation.readRegular(File.join(folder, Managed::Default::ZoneCatalogue)).lines

        unless lines.shift? == "TIMEZONES"
          raise ArgumentError.new(Managed::Default::TimezoneInvalid)
        end
        lines.map do |line|
          zone = line.strip

          unless zone.matches?(Managed::Default::ZonePattern)
            raise ArgumentError.new("Invalid timezone #{zone}")
          end
          zone
        end.uniq
      end
    rescue ismFailure
      ISM::Error.propagate(ismFailure)
    end

    def self.state(root, key)
      File.join(root, Path::RuntimeDataDirectory, Managed::Default::Directory, key.split(':').last, Managed::Default::Record)
    rescue ismFailure
      ISM::Error.propagate(ismFailure)
    end

    def self.atomic(path, content)
      dir = File.dirname(path)
      parent = dir

      until File.exists?(parent)
        if File.symlink?(parent)
          raise IO::Error.new("Unsafe component directory #{dir}")
        end
        parent = File.dirname(parent)
      end

      unless File.realpath(parent) == parent
        raise IO::Error.new("Unsafe component directory #{parent}")
      end
      Dir.mkdir_p(dir)
      unless File.realpath(dir) == dir
        raise IO::Error.new("Unsafe component directory #{dir}")
      end
      File.tempfile(Managed::Default::PlanPrefix, dir: dir) do |tmp|
        tmp.print(content)
        tmp.flush
        tmp.fsync
        tmp.close
        File.chmod(tmp.path, 0o644)
        File.rename(tmp.path, path)
      ensure
        tmp.close
        File.delete?(tmp.path)
      end
    rescue ismFailure
      ISM::Error.propagate(ismFailure)
    end

    def self.checkOwner(root, key, path)
      file = File.join(root, path)

      unless File.realpath(File.dirname(file)) == File.dirname(file)
        raise ArgumentError.new("Unsafe component directory for #{path}")
      end
      record = state(root, key)
      current = Software::Information::InstalledFile.capture(path, file)

      if File.exists?(record)
        previous = PatchInformation.readRegular(record).lines

        unless current && previous == [path, current.checksum]
          raise ArgumentError.new("Administrator changes detected in #{path}. Review the file before resolving #{key}.")
        end
      elsif current
        raise ArgumentError.new(Core::Interface.conflict(path, Core::Interface::Default::Unmanaged, key))
      end
    rescue ismFailure
      ISM::Error.propagate(ismFailure)
    end

    def self.publish(root, key, value)
      path = Default::Supported[key]
      file = File.join(root, path)
      checkOwner(root, key, path)
      if key == Default::Timezone
        unless value.matches?(Managed::Default::ZonePattern)
          raise ArgumentError.new("Invalid timezone #{value}")
        end
        directory = File.join(root, Default::ZoneDirectory)
        target = File.join(directory, value)

        unless File.realpath(directory) == directory && File.realpath(target).starts_with?(directory + "/") && File.file?(target)
          raise ArgumentError.new("Invalid installed timezone #{value}")
        end
        File.open(target) { |io|
          unless io.read_string(4) == Managed::Default::TimezoneMagic
            raise ArgumentError.new("Invalid timezone data")
          end
        }
        link = File.join("..", Default::ZoneDirectory, value)

        if File.symlink?(file) && File.readlink(file) == link
          return
        end
        tmp = file + ".ism-" + Random::Secure.hex(12)
        File.symlink(link, tmp)
        begin
          File.rename(tmp, file)
        ensure
          File.delete?(tmp)
        end
        unless File.readlink(file) == link
          raise IO::Error.new(Managed::Default::ZoneVerify)
        end
      else
        unless Default::LocalePattern.matches?(value)
          raise ArgumentError.new(Default::LocaleInvalid)
        end

        content = "#{Default::LanguageVariable}=#{value}\n"

        if File.file?(file) && !File.symlink?(file) && File.read(file) == content
          return
        end
        atomic(file, content)
        unless File.read(file) == content
          raise IO::Error.new(Managed::Default::LocaleVerify)
        end
      end
      record = Software::Information::InstalledFile.capture(path, file).not_nil!
      atomic(state(root, key), "#{path}\n#{record.checksum.not_nil!}\n")
    rescue ismFailure
      ISM::Error.propagate(ismFailure)
    end
  end

  class Registry
    def guardFiles(root, stage, files, identity)
      if files.includes?(File.join(stage, Core::Environment::Default::Profile))
        raise ArgumentError.new(Core::Interface.conflict(Core::Environment::Default::Profile, Core::Environment::Default::Name, identity))
      end

      Managed::Default::Supported.each do |key, path|
        unless @definitions.has_key?(key) || File.exists?(Managed.state(root, key))
          next
        end
        if files.includes?(File.join(stage, path))
          raise ArgumentError.new(Core::Interface.conflict(path,key,identity))
        end
      end
    rescue ismFailure
      ISM::Error.propagate(ismFailure)
    end

    def validateValues
      {Managed::Default::Architecture, Managed::Default::Language, Managed::Default::Timezone}.each do |key|
        unless @values.has_key?(key)
          raise ArgumentError.new("Missing mandatory component #{key}")
        end
        validate(key)
      end
      if @values.has_key?(Managed::Default::Architecture) && Ism.settings.systemTargetArchitecture != Managed::Default::Target
        raise ArgumentError.new(Managed::Default::InvalidTarget)
      end
      unless @values.has_key?(Managed::Default::Language)
        return
      end
      validate(Managed::Default::Library)
      if choices(Managed::Default::Language).any? { |v| v != Managed::Default::DefaultLocale } && !localeGenerator?
        raise ArgumentError.new(Managed::Default::NoGenerator)
      end
    rescue ismFailure
      ISM::Error.propagate(ismFailure)
    end

    def localeGenerator?
      candidates(Managed::Default::Library).any? { |s| choices(Managed::Default::Library).includes?(s.fullName) && s.field(Managed::Default::GeneratorField) == Managed::Default::Generator }
    rescue ismFailure
      ISM::Error.propagate(ismFailure)
    end

    def applyValues(root, previous)
      validateValues
      Managed::Default::Supported.each do |key, path|
        Managed.checkOwner(root, key, path)
      end
      if @values.has_key?(Managed::Default::Language)
        profile = File.join(root, Core::Environment::Default::Profile)
        scripts = Dir.glob(File.join(File.dirname(profile), Core::Environment::Default::Scripts))
        scripts << File.dirname(File.dirname(profile)) + Core::Environment::Default::LoginProfile

        scripts.each do |script|
          if File.file?(script) && File.realpath(script) == script &&
             Software::Configuration::Lifecycle.safeRead(path: script).each_line.any? { |line| Managed::Default::LocaleOverride.matches?(line) }
            raise ArgumentError.new(Managed::Default::OverrideError % script)
          end
        end

        values = choices(Managed::Default::Language)

        values.each do |id|
          if id == Managed::Default::DefaultLocale
            next
          end
          category = File.join(root, Managed::Default::LocaleDirectory, id, Managed::Default::LocaleCategory)

          if previous[Managed::Default::Language]?.try(&.includes?(id)) && File.file?(category) && File.size(category) > 0
            next
          end
          # Only the trusted manager supplies the command and target. Locale
          # identifiers have already been checked against the port catalogue.
          args = [root, Managed::Default::LocaleTool, Managed::Default::NoArchive, Managed::Default::Input, id.sub(Managed::Default::LocaleSuffix, ""), Managed::Default::Encoding, Managed::Default::UTF8, id]
          status = Process.run(CommandLine::Default::CommandFile::Chroot.find! { |p| File::Info.executable?(p) }, args,
            clear_env: true, env: Managed::Default::LocaleEnvironment, error: STDERR)
          unless status.success? && File.file?(category) && File.size(category) > 0
            raise IO::Error.new("Cannot generate locale #{id}")
          end
        end
        Managed.publish(root, Managed::Default::Language, environment(Managed::Default::SystemScope)[Managed::Default::LanguageVariable])
      end
      if @values.has_key?(Managed::Default::Timezone)
        Managed.publish(root, Managed::Default::Timezone, choices(Managed::Default::Timezone).first)
      end
    rescue ismFailure
      ISM::Error.propagate(ismFailure)
    end
  end
end
