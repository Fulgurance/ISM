module ISM
    module Option
        class Software
            class ShowAdditionalDependencies
                module Default

                    ShortText = "-sad"
                    LongText = "showadditionaldependencies"
                    Description = "List local dependencies and their scope."
                    Usage = "#{CommandLine::Default::Name} software [name] showadditionaldependencies"
                    Examples = Array(String){"#{CommandLine::Default::Name} software Firefox showadditionaldependencies"}

                end
            end
        end
    end
end
