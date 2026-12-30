module ISM

    class Software

        class Configuration

            module Default

                DisabledChoices = %w(no off disabled false)
                Filename = "Configuration.inf"
                Map = "ConfigurationSecurityMap.inf"
                Invalid = "Invalid configuration descriptor"
                Shadow = "A global %s could override a conditional value. Edit the file directly."
                Unsupported = "Unsupported or ambiguous configuration syntax"
                InvalidValue = "Invalid value for %s"
                UnknownOwner = "An installed software record is unreadable. Cannot check configuration ownership."
                Unsafe = "Unsafe or unowned configuration destination"
                Changed = "The configuration changed during editing"
                Missing = "No installed configuration descriptor is available"
                Absent = "Not set"
                Hidden = "********"
                FileFields = %w(path description format creatable separator comments quotation caseSensitive sectionCaseSensitive flags allowEquals allowEmpty firstValueWins scopes includes blocks selectorSeparator forbiddenPrefixes entries)
                Operations = %w(addition update removal)
                RequestsField = "operations"
                Renamed = "renamedFrom"
                Deprecated = "deprecated"
                EntryFields = %w(keyword renamedFrom deprecated operations description type section default minimum maximum values enabledValue disabledValue multiple separator units operator padding)
                Formats = %w(ini directive assignment keyvalue)
                Types = %w(boolean integer decimal string enumeration path directory address hostname port size duration list secret flag relativepath)
                MaximumBytes = 4194304
                PathPart = /\A[a-zA-Z0-9_+.-]+\z/
                Keyword = /\A[A-Za-z_][A-Za-z0-9_.-]*\z/
                Controls = /[[:cntrl:]]/
            end
        end
    end
end
