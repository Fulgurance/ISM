module ISM
    module Option
        class Software
            class RemoveDependency
                module Default

                    ShortText = "-rd"
                    LongText = "removedependency"
                    Description = "Remove a local dependency without uninstalling software."
                    Usage = "#{CommandLine::Default::Name} software [name] removedependency [dependency]"
                    Examples = Array(String){"#{CommandLine::Default::Name} software Firefox removedependency Libxml2"}

                end
            end
        end
    end
end
