module ISM

    module Option

        class Software

            class Show

                module Default

                    Selector = "Choose %s to %s (default %s)    "
                    ShortText = "-s"
                    LongText = "show"
                    Description = "Show versions, build options and local patches."
                    Usage = "#{CommandLine::Default::Name} software [name] show"
                    Examples = ["#{CommandLine::Default::Name} software Python show"]
                    Website = "Website"
                    Architecture = "Architecture"
                    Available = "Available"
                    Options = "Build options"
                    Choices = "Dependencies"
                    SoftwareLabel = "Software"
                    Versions = "Versions"
                    BuiltWith = "Built with"
                    EnabledCount = "%d enabled"
                    FieldWidth = 18
                    Roles = {"COMPONENTS" => "Components", "PROVIDES" => "Implementations"}
                    Patches = "Patches"
                    Local = "Local"
                    Inspect = "%d    ism software showpatches %s"
                    StateWidth = 12
                end
            end
        end
    end
end
