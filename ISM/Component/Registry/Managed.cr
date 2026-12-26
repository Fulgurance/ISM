module ISM::Component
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
          status = ISM::Log.run(command: CommandLine::Default::CommandFile::Chroot.find! { |p| File::Info.executable?(p) }, args: args,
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
