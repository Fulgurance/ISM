module ISM
    class CommandLine
        module Default
            module PreferenceText
                Redacted = "Build command omitted because it contains software build variables."
                Blocked = "Installation blocked by the software blacklist for %s."
                Missing = "Use an unambiguous software name or version, for example @ProgrammingLanguages-Main:Python. Received %s."
                Empty = "The software blacklist is empty."
                Saved = "Saved software settings for %s."
                Environment = "Build environment for %s before installer overrides"
                Target = "target"
                General = "software"
                Release = "version"
            end
        end
    end
end
