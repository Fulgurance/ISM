module ISM
    module Option
        class Software
            class DeletePatch
                module Default
                    Heading = "Local patches"
                    Status = "Removed"
                    Label = "Patch"

                    ShortText = "-dp"
                    LongText = "deletepatch"
                    Description = "Remove a local patch and its descriptor for this version."
                    Usage = "#{CommandLine::Default::Name} software [softwarename-version] deletepatch [patchname]"
                    Examples = Array(String){"#{CommandLine::Default::Name} software Python-3.13.0 deletepatch Fix.patch"}
                    Failure = "Patch operation failed. %s"
                    Text1 = "Deleting patch "
                    Text2 = " for the software "
                end
            end
        end
    end
end
