module ISM
    class Software
        class Settings
            module Default

                DependencyRequest = /\A((?:@[\w-]+:)?[\w.-]+)([<>=].*?)?(\([\w.-]+(?:,[\w.-]+)*\))?\z/
                VersionConstraint = /\A(?:=|[<>]=?)\d+\.\d+\.\d+(?:[-+][\w.-]+)?(?: ~ [<>]=?\d+\.\d+\.\d+(?:[-+][\w.-]+)?)?\z/
                InvalidDependency = "Invalid additional dependency %s. Use a software name or a dependency descriptor."
                InvalidExclusion = "Invalid excluded dependency %s. Expected @Port:Software."
                AnyVersion = ">=0.0.0"

            end
        end
    end
end
