class ISM::Software::Configuration
    module Lifecycle
        module Default
            Temporary = ".ism-merge-"
            Copy = "/usr/bin/cp"
            Attributes = %w(--attributes-only --preserve=all --)
            Files = "CONFIGURATIONFILES"
            Prefix = "    path: "
            ConfigRoot = "/etc/"
            External = "External"
            Warning = "Check configuration %s before using the new version"
            Retained = "Preserved configuration %s"
            RetainedDirectory = "retainedconfigurations"
            ComparisonSkipped = "Cannot compare settings with the previous configuration descriptor"
        end
    end
end
