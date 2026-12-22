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
  end
end
