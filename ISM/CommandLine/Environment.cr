module ISM

  class CommandLine

    def crossContext?
      @hostSettings.targetPath != File::SEPARATOR_STRING && SystemInformation.loadConfiguration(
        path: targetSystemInformationFilePath, createMissing: false).handleChroot
    rescue ismFailure
      ISM::Error.propagate(ismFailure)
    end

    def effectiveBuildJobs
      jobs = crossContext? ? @hostSettings.targetBuildJobs : @hostSettings.buildJobs(forTarget: false)

      if !Settings::Default::BuildJobsFilter.matches?(jobs)
        raise ArgumentError.new(Settings::Default::ErrorBuildJobsInvalidValueAdviceText)
      end

      return jobs
    rescue ismFailure
      ISM::Error.propagate(ismFailure)
    end

    def effectiveBuildOptions
      if crossContext?
        @hostSettings.targetBuildOptions
      else
        @hostSettings.buildOptions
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
