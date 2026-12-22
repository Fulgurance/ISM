module ISM
    class CommandLine
        module Default::AdditionalDependency

            SelfReference = "Software cannot depend on itself."
            Unavailable = "No matching software version with the requested options is available for %s."
            Missing = "No matching local dependency in this scope. Use showadditionaldependencies to check its name and scope."
            Ambiguous = "Multiple local dependencies match. Specify the full descriptor shown by showadditionaldependencies."
            Duplicate = "This local dependency is already set for %s."
            Unique = "Select %s with selectdependency because it belongs to a provider choice."
            Empty = "No additional dependencies for %s."
            General = "All versions"
            Supplied = " (also declared by the port)"
            Heading = "Additional dependencies for %s"

        end
    end
end
