module ISM

    module Option

        class Software

            class SelectDependency < CommandLine::Option

                module Default

                    ShortText = "-sd"
                    LongText = "selectdependency"
                    Description = "Select one of the mutually exclusive dependencies."
                    Usage = "#{CommandLine::Default::Name} software [softwarename] selectdependency [dependencyname]"
                    Examples = Array(String){"#{CommandLine::Default::Name} software [softwarename] selectdependency [dependencyname]"}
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
                            Default::Description,
                            usage: Default::Usage,
                            examples: Default::Examples,
                            minimumArguments: 2,
                            subjectFirst: true)
                end

                def start
                    if ARGV.size == 2 || ARGV.size == 3
                        showHelp
                    else
                        matchingSoftware = Ism.getSoftwareInformation(ARGV[1].downcase, allowSearchByNameOnly: true)

                        if matchingSoftware.fullName == ""
                            puts "#{Default::NoMatchFound}#{ARGV[1].colorize(ISM::Core::Colour::Default::Green)}"
                            puts Default::NoMatchFoundAdvice
                            Ism.exitProgram(code: ISM::Core::ExitCode::SoftwareNotFound)
                        else
                            if ARGV[2] == @shortText || ARGV[2] == @longText

                                dependency = Ism.getSoftwareInformation(ARGV[3].downcase, allowSearchByNameOnly: true)

                                dependencyText = "#{("@#{dependency.port}").colorize(ISM::Core::Colour::Default::Red)}:#{dependency.name.colorize(ISM::Core::Colour::Default::Green)}"
                                matchingSoftwareText = "#{("@#{matchingSoftware.port}").colorize(ISM::Core::Colour::Default::Red)}:#{matchingSoftware.name.colorize(ISM::Core::Colour::Default::Green)}"

                                if matchingSoftware.selectUniqueDependency(dependency.fullName)
                                    matchingSoftware.saveSelection

                                    ISM::Core::Notification.runningProcess(   "#{Default::SetText1}#{dependencyText}#{Default::SetText2}#{matchingSoftwareText}")
                                else
                                    ISM::Core::Notification.error( "#{Default::DependencyNoMatchFound1}#{dependencyText}#{Default::DependencyNoMatchFound2}#{matchingSoftwareText}",nil)
                                    Ism.exitProgram(code: ISM::Core::ExitCode::MissingSelectedDependency)
                                end
                            else
                                showHelp
                            end
                        end
                    end

                rescue ismFailure
                    ISM::Error.propagate(ismFailure)
                end

            end

        end
        
    end

end
