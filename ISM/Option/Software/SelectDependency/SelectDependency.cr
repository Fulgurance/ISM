module ISM

    module Option

        class Software

            class SelectDependency < CommandLine::Option

                module Default

                    ShortText = "-sd"
                    LongText = "selectdependency"
                    Description = "Select a dependency from a group of mutually exclusive choices\n\t\t\t\tUsage:\n\t\t\t\t#{CommandLine::Default::Name} software [softwarename] selectdependency [dependencyname]"
                    ShowHelpDescription = "Select a software dependency"
                    ShowHelpExampleText1 = "Usage:"
                    ShowHelpExampleText2 = "#{CommandLine::Default::Name} software [softwarename] selectdependency [dependencyname]"
                    NoMatchFound = "No match found with the database for "
                    NoMatchFoundAdvice = "Try synchronizing the port database."
                    SetText1 = "Enabling the dependency "
                    SetText2 = " for the software "
                    DependencyNoMatchFound1 = "No matching dependency named "
                    DependencyNoMatchFound2 = " found for the software "

                end

                def initialize
                    super(  Default::ShortText,
                            Default::LongText,
                            Default::Description)
                end

                def start
                    if ARGV.size == 2 || ARGV.size == 3
                        showHelp
                    else
                        matchingSoftware = Ism.getSoftwareInformation(ARGV[1].downcase, allowSearchByNameOnly: true)

                        if matchingSoftware.fullName == ""
                            puts Default::NoMatchFound + "#{ARGV[1].colorize(ISM::Core::Colour::Default::Green)}"
                            puts Default::NoMatchFoundAdvice
                        else
                            if ARGV[2] == @shortText || ARGV[2] == @longText

                                dependency = Ism.getSoftwareInformation(ARGV[3].downcase, allowSearchByNameOnly: true)

                                dependencyText = "#{("@"+dependency.port).colorize(ISM::Core::Colour::Default::Red)}:#{dependency.name.colorize(ISM::Core::Colour::Default::Green)}"
                                matchingSoftwareText = "#{("@"+matchingSoftware.port).colorize(ISM::Core::Colour::Default::Red)}:#{matchingSoftware.name.colorize(ISM::Core::Colour::Default::Green)}"

                                if matchingSoftware.selectUniqueDependency(dependency.fullName)
                                    matchingSoftware.writeConfiguration(matchingSoftware.settingsFilePath)

                                    ISM::Core::Notification.runningProcess(   Default::SetText1 +
                                                                    dependencyText +
                                                                    Default::SetText2 +
                                                                    matchingSoftwareText)
                                else
                                    ISM::Core::Notification.error( Default::DependencyNoMatchFound1 +
                                                                dependencyText +
                                                                Default::DependencyNoMatchFound2 +
                                                                matchingSoftwareText,nil)
                                end
                            else
                                showHelp
                            end
                        end
                    end

                end

                def showHelp
                    puts    Default::ShowHelpDescription +
                            "\n\n\t" + Default::ShowHelpExampleText1 +
                            "\n\t" + "#{Default::ShowHelpExampleText2.colorize(ISM::Core::Colour::Default::Green)}"
                end

            end

        end
        
    end

end
