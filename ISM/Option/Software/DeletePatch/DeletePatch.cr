module ISM

    module Option

        class Software

            class DeletePatch < CommandLine::Option

                module Default

                    ShortText = "-dp"
                    LongText = "deletepatch"
                    Description = "Delete a local patch for software\n\t\t\t\tUsage:\n\t\t\t\t#{CommandLine::Default::Name} software [softwarename-softwareversion] deletepatch [patchpath]"
                    ShowHelpDescription = "Delete a local patch for software"
                    ShowHelpExampleText1 = "Usage:"
                    ShowHelpExampleText2 = "#{CommandLine::Default::Name} software [softwarename-softwareversion] deletepatch [patchpath]"
                    NoMatchFound = "No match found with the database for "
                    NoMatchFoundAdvice = "Try synchronizing the port database."
                    Text1 = "Deleting patch "
                    Text2 = " for the software "
                    NoFileFound1 = "The patch "
                    NoFileFound2 = " doesn't exist for the software "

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

                        if matchingSoftware.name == ""
                            puts Default::NoMatchFound + "#{ARGV[1].colorize(ISM::Core::Colour::Default::Green)}"
                            puts Default::NoMatchFoundAdvice
                        else
                            if ARGV[2] == @shortText || ARGV[2] == @longText
                                patchName = ARGV[3]

                                if Ism.deletePatch(patchName,matchingSoftware.versionName)
                                    ISM::Core::Notification.runningProcess(   Default::Text1 +
                                                                patchName +
                                                                Default::Text2 +
                                                                matchingSoftware.name)
                                else
                                    ISM::Core::Notification.error( Default::NoFileFound1 +
                                                            patchName +
                                                            Default::NoFileFound2 +
                                                            matchingSoftware.name,nil)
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
