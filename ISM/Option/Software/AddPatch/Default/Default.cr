module ISM
    module Option
        class Software
            class AddPatch
                module Default
                    Heading = "Local patches"
                    Status = "Registered"
                    Label = "Patch"

                    ShortText = "-ap"
                    LongText = "addpatch"
                    Description = "Add a local .patch file and its matching .inf descriptor for this version."
                    Usage = "#{CommandLine::Default::Name} software [softwarename-version] addpatch [patchpath]"
                    Examples = Array(String){"#{CommandLine::Default::Name} software Python-3.13.0 addpatch ./Fix.patch"}
                    Failure = "Patch operation failed. %s"
                    Text1 = "Adding patch "
                    Text2 = " for the software "
                end
            end
        end
    end
end
