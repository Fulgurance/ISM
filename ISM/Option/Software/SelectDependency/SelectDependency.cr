module ISM
    module Option
        class Software
            class SelectDependency < CommandLine::Option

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
                            Core::Interface.paragraph(text: Core::Interface::Default::NoMatch % ARGV[1])
                            Ism.exitProgram(code: ISM::Core::ExitCode::SoftwareNotFound)
                        else
                            if ARGV[2] == @shortText || ARGV[2] == @longText

                                dependency = Ism.getSoftwareInformation(ARGV[3].downcase, allowSearchByNameOnly: true)

                                dependencyText = "#{("@#{dependency.port}").colorize(ISM::Core::Colour::Default::Red)}:#{dependency.name.colorize(ISM::Core::Colour::Default::Green)}"
                                matchingSoftwareText = "#{("@#{matchingSoftware.port}").colorize(ISM::Core::Colour::Default::Red)}:#{matchingSoftware.name.colorize(ISM::Core::Colour::Default::Green)}"

                                if matchingSoftware.selectUniqueDependency(dependency.fullName)
                                    matchingSoftware.saveSelection

                                    Core::Display.heading(text: Core::Interface::Default::Choice)
                                    Core::Notification::CatalogueDisplay.title(software: matchingSoftware)
                                    puts
                                    Core::Display.field(label: Core::Interface::Default::Dependency, value: ARGV[3], colour: Core::Colour::Default::White)
                                    Core::Interface.field(label: Core::Interface::Default::Status, value: Default::Status, colour: Core::Colour::Default::Green)
                                    puts
                                    Core::Display.field(label: Core::Interface::Default::Rebuild, value: Core::Interface::Default::RebuildHint % ARGV[1], colour: Core::Colour::Default::Green)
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
