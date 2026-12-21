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
      targetSystemInformation.handleChroot && @settings.rootPath != "/"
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

    def commandEnvironment(explicit, flags)
      values = explicit.dup

      Core::Environment::Default::Flags.each do |name|
        unless flags.empty? && @buildVariables.has_key?(name)
          if flags.empty?
            values[name] ||= effectiveBuildOptions
          else
            values[name] ||= flags
          end
        end
      end
      values
    rescue ismFailure
      ISM::Error.propagate(ismFailure)
    end

    def effectiveEnvironment(software)
      flags = effectiveBuildOptions
      result = @registry.environment(Core::Environment::Default::Build, flags)
      Core::Environment::Default::Flags.each { |key| result[key] ||= flags }
      result.merge!(buildOverrides(software))
    rescue ismFailure
      ISM::Error.propagate(ismFailure)
    end
  end
end
