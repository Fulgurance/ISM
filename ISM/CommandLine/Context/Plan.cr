module ISM

  module CommandLine::Context

    private def securityProviders(settings)
      entries = Core::Security::Resolution.requirements(settings: settings).map do |name|
        Software::Information::Parser.parseDependencyDescriptor(descriptor: Core::Security::Policy::Default::ImplementationPrefix + name)
      end

      @registry.expand(entries: entries)
    rescue failure
      ISM::Error.propagate(failure)
    end

    private def securityKernelRequirements(settings)
      plan = Core::Security::Resolution.dependencyPlan(settings: settings)

      names = plan.keys | plan.values.flatten | [Core::Security::Policy::Default::WorkspaceProvider]
      rules = Core::Security::Resolution.parse(data: settings.fallbackRules)

      if settings.storageRecovery == Core::Security::Policy::Default::Required
        names << Core::Security::Policy::Default::RecoveryProvider
      end

      if settings.processIsolation != Core::Security::Policy::Default::Off
        names << Core::Security::Policy::Default::ProcessProvider
      end

      unless rules.preference(name: Core::Security::Policy::Default::Source) == Core::Security::Policy::Default::PlainSource
        names << Core::Security::Policy::Default::SealedSource
      end

      policy = Core::Security::Policy::Default::Methods[Core::Security::Policy::Default::ElfInspection]
      providers = policy.flat_map { |method| Core::Security::Resolution.implementation(name: method).requirements }
      names |= providers & Core::Security::Resolution.requirements(settings: settings)

      if plan.values.any? { |attachments| !attachments.empty? }
        formats = Core::Security::Resolution.parse(data: settings.fallbackRules).imageFormats

        formats.each do |format|
          names << (format == Core::Security::Policy::Default::Squash ? Core::Security::Policy::Default::SquashMount : Core::Security::Policy::Default::ImageMount)
        end
      end

      names.flat_map do |name|
        key = Core::Security::Policy::Default::ImplementationPrefix + name
        fields = @registry.definitions[key]? || raise ArgumentError.new(Core::Security::Policy::Default::MissingDefinition % key)

        fields[Core::Security::Policy::Default::KernelField]? || raise ArgumentError.new(Core::Security::Policy::Default::MissingDefinition % key)
      end.uniq
    rescue failure
      ISM::Error.propagate(failure)
    end
  end
end
