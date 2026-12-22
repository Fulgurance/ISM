module ISM

    module Option

        class Software < CommandLine::Option

            module Default

                ShortText = "-so"
                LongText = "software"
                Description = "Install, configure, and remove software."
                Usage = "#{CommandLine::Default::Name} software [command]"
                Examples = Array(String){"#{CommandLine::Default::Name} software search python"}
                Options = [ Option::Software::Search.new,
                            Option::Software::Blacklist.new,
                            Option::Software::Unblacklist.new,
                            Option::Software::ShowBlacklist.new,
                            Option::Software::AddDependency.new,
                            Option::Software::RemoveDependency.new,
                            Option::Software::ExcludeDependency.new,
                            Option::Software::RestoreDependency.new,
                            Option::Software::ShowExcludedDependencies.new,
                            Option::Software::ShowAdditionalDependencies.new,
                            Option::Software::SetBuildVariable.new,
                            Option::Software::UnsetBuildVariable.new,
                            Option::Software::ShowBuildEnvironment.new,
                            Option::Software::ResetBuildEnvironment.new,
                            Option::Software::ShowPatches.new,
                            Option::Software::ShowVulnerabilities.new,
                            Option::Software::ShowSecurityMap.new,
                            Option::Software::ShowConfiguration.new,
                            Option::Software::SearchConfiguration.new,
                            Option::Software::ShowConfigurationHistory.new,
                            Option::Software::ReviewConfiguration.new,
                            Option::Software::SetConfiguration.new,
                            Option::Software::ResetConfiguration.new,
                            Option::Software::EditConfiguration.new,
                            Option::Software::Update.new,
                            Option::Software::Install.new,
                            Option::Software::InstallTemporary.new,
                            Option::Software::InstallWithoutCheckpoint.new,
                            Option::Software::Uninstall.new,
                            Option::Software::Rebuild.new,
                            Option::Software::SelectDependency.new,
                            Option::Software::EnableOption.new,
                            Option::Software::DisableOption.new,
                            Option::Software::AddPatch.new,
                            Option::Software::DeletePatch.new]

            end

            def initialize
                super(  Default::ShortText,
                        Default::LongText,
                        Default::Description,
                        Default::Options,
                        usage: Default::Usage,
                        examples: Default::Examples)
            end

        end

    end

end
