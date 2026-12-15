module ISM

    module Option

        class Software

            class DisableOption < CommandLine::Option

                module Default

                    ShortText = "-do"
                    LongText = "disableoption"
                    Description = "Disable a specific software option\n\t\t\t\tUsage:\n\t\t\t\t#{CommandLine::Default::Name} software [softwarename] disableoption [optionname]"
                    ShowHelpDescription = "Disable a specific software option"
                    ShowHelpExampleText1 = "Usage:"
                    ShowHelpExampleText2 = "#{CommandLine::Default::Name} software [softwarename] disableoption [optionname]"
                    NoMatchFound = "No match found with the database for "
                    NoMatchFoundAdvice = "Try synchronizing the port database."
                    SetText1 = "Disabling the option "
                    SetText2 = " for the software "
                    OptionNoMatchFound1 = "No matching option named "
                    OptionNoMatchFound2 = " found for the software "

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

                        if !matchingSoftware.isValid
                            puts Default::NoMatchFound + "#{ARGV[1].colorize(ISM::Core::Colour::Default::Green)}"
                            puts Default::NoMatchFoundAdvice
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

                                matchingSoftwareText = "#{("@"+matchingSoftware.port).colorize(ISM::Core::Colour::Default::Red)}:#{matchingSoftware.name.colorize(ISM::Core::Colour::Default::Green)}"

                                if match
                                    conflict = matchingSoftware.optionGroupConflict(matchingOption.name)

                                    if conflict
                                        ISM::Core::Notification.error(conflict, nil)
                                        Ism.exitProgram(code: 1)
                                    end

                                    conflict = matchingSoftware.optionGroupConflict(matchingOption.name)

                                    if conflict
                                        ISM::Core::Notification.error(conflict, nil)
                                        Ism.exitProgram(code: 1)
                                    end

                                    matchingSoftware.writeConfiguration(matchingSoftware.settingsFilePath)
                                    ISM::Core::Notification.runningProcess(   Default::SetText1 +
                                                                "#{matchingOption.name.colorize(ISM::Core::Colour::Default::Green)}" +
                                                                Default::SetText2 +
                                                                matchingSoftwareText)
                                else
                                    ISM::Core::Notification.error( Default::OptionNoMatchFound1 +
                                                            "#{ARGV[3].colorize(ISM::Core::Colour::Default::Green)}" +
                                                            Default::OptionNoMatchFound2 +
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
                            "\t" + "#{Default::ShowHelpExampleText2.colorize(ISM::Core::Colour::Default::Green)}"
                end

            end

        end
        
    end

end
