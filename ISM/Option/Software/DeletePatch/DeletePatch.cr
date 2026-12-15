module ISM

    module Option

        class Software

            class DeletePatch < CommandLine::Option

                module Default

                    ShortText = "-dp"
                    LongText = "deletepatch"
                    Description = "Delete a local patch and its descriptor for this version\n\t\t\t\tUsage:\n\t\t\t\t#{CommandLine::Default::Name} software [softwarename-softwareversion] deletepatch [patchname]"
                    ShowHelpDescription = "Delete a local patch and its descriptor for this version"
                    ShowHelpExampleText1 = "Usage:"
                    ShowHelpExampleText2 = "#{CommandLine::Default::Name} software [softwarename-softwareversion] deletepatch [patchname]"
                    Failure = "Patch operation failed. %s"
                    Text1 = "Deleting patch "
                    Text2 = " for the software "
                end

                def initialize
                    super(  Default::ShortText,
                            Default::LongText,
                            Default::Description)
                end

                def start
                    if ARGV.size != 4 || ![Default::ShortText, Default::LongText].includes?(ARGV[2]?)
                        showHelp
                        return
                    end

                    software = ShowPatches.resolve(request: ARGV[1])
                    Ism.deletePatch(patchName: ARGV[3], software: software)
                    Core::Notification.runningProcess("#{Default::Text1}#{ARGV[3]}#{Default::Text2}#{software.colouredFullVersionName}")
                rescue exception
                    Core::Notification.error(message: Default::Failure % exception.message.to_s.inspect, error: nil)
                    Ism.exitProgram(code: 1)
                end

                def showHelp
                    puts    "#{Default::ShowHelpDescription}\n\n\t#{Default::ShowHelpExampleText1}\n\t#{Default::ShowHelpExampleText2.colorize(ISM::Core::Colour::Default::Green)}"
                end

            end

        end
        
    end

end
