module ISM
    module Core
        module Notification
            class SecurityMapDisplay
                module Default
                    Heading = "Security map"

                    Configuration = "Default configuration"
                    DirectoryHeading = "Directory descriptors"
                    FileHeading = "File descriptors"
                    UntypedHeading = "Descriptors without a specified type"
                    DirectoryType = "directory"
                    FileType = "file"
                    TypeTitle = "Type"
                    Owner = "Owner"
                    Group = "Group"
                    Mode = "Mode"
                    Capabilities = "Capabilities"
                    Access = "ACL"
                    Children = "Default child ACL"
                    Label = "SELinux"
                    None = "None"
                    Indent = "  "
                    TargetsIndent = "      "
                    Pattern = /[?*]+(?:\.[^\/\s*?]+)?/
                    CommonMode = "0755"
                    DirectoryWidth = 21
                    FileWidth = 29

                end
            end
        end
    end
end
