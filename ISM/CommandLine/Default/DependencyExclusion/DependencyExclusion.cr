module ISM
    class CommandLine
        module Default::DependencyExclusion

            Missing = "%s is not a mandatory dependency of %s. Check the port, version and enabled options."
            NotExcluded = "%s is not excluded in this scope. Check showexcludeddependencies for the saved scope."
            Ambiguous = "Several dependencies match %s. Use the full @Port:Software name."
            AlreadyExcluded = "%s is already excluded in this scope."
            Warning = "Warning! Excluding %s from %s can cause build or runtime failures."
            Local = "A local addition also requires %s. Review showadditionaldependencies."
            Empty = "No excluded dependencies for %s."
            Heading = "Excluded dependencies for %s"
            General = "All versions"
            Inactive = " (no matching mandatory declaration)"
            StillExcluded = "Another scope still excludes %s. Check showexcludeddependencies."

        end
    end
end
