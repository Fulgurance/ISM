module ISM
    module Option
        class Software
            class DisableOption < CommandLine::Option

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

                        if !matchingSoftware.isValid
                            Core::Interface.paragraph(text: Core::Interface::Default::NoMatch % ARGV[1])
                            Ism.exitProgram(code: ISM::Core::ExitCode::SoftwareNotFound)
                        else
                            if ARGV[2] == @shortText || ARGV[2] == @longText
                                match = false
                                matchingOption = ISM::Software::Option.new

                                matchingSoftware.options.each do |option|
                                    if ARGV[3] == option.name || ARGV[3] == option.name.downcase
                                        matchingSoftware.disableOption(option.name)
                                        matchingOption = option
                                        match = true
                                    end
                                end

                                matchingSoftwareText = "#{("@#{matchingSoftware.port}").colorize(ISM::Core::Colour::Default::Red)}:#{matchingSoftware.name.colorize(ISM::Core::Colour::Default::Green)}"

                                if match
                                    conflict = matchingSoftware.optionGroupConflict(matchingOption.name)

                                    if conflict
                                        ISM::Core::Notification.error(conflict, nil)
                                        Ism.exitProgram(code: ISM::Core::ExitCode::DependencyConflict)
                                    end

                                    matchingSoftware.saveSelection(optionName: matchingOption.name)
                                    Core::Display.heading(text: Core::Interface::Default::Options)
                                    Core::Notification::CatalogueDisplay.title(software: matchingSoftware)
                                    puts
                                    Core::Display.field(label: Core::Interface::Default::Option, value: ARGV[3], colour: Core::Colour::Default::White)
                                    Core::Interface.field(label: Core::Interface::Default::Status, value: Default::Status, colour: Core::Colour::Default::SoftRed)
                                    puts
                                    Core::Display.field(label: Core::Interface::Default::Rebuild, value: Core::Interface::Default::RebuildHint % ARGV[1], colour: Core::Colour::Default::Green)
                                else
                                    ISM::Core::Notification.error( "#{Default::OptionNoMatchFound1}#{ARGV[3].colorize(ISM::Core::Colour::Default::Green)}#{Default::OptionNoMatchFound2}#{matchingSoftwareText}",nil)
                                    Ism.exitProgram(code: ISM::Core::ExitCode::UnknownOption)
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
