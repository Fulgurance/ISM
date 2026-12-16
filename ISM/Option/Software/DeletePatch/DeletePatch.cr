module ISM

    module Option

        class Software

            class DeletePatch < CommandLine::Option

                module Default

                    ShortText = "-dp"
                    LongText = "deletepatch"
                    Description = "Remove a local patch and its descriptor for this version."
                    Usage = "#{CommandLine::Default::Name} software [softwarename-version] deletepatch [patchname]"
                    Examples = Array(String){"#{CommandLine::Default::Name} software Python-3.13.0 deletepatch Fix.patch"}
                    Failure = "Patch operation failed. %s"
                    Text1 = "Deleting patch "
                    Text2 = " for the software "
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
                    if ARGV.size != 4 || ![Default::ShortText, Default::LongText].includes?(ARGV[2]?)
                        showHelp
                        return
                    end

                    software = ShowPatches.resolve(request: ARGV[1])
                    Ism.deletePatch(patchName: ARGV[3], software: software)
                    Core::Notification.runningProcess("#{Default::Text1}#{ARGV[3]}#{Default::Text2}#{software.colouredFullVersionName}")
                rescue exception
                    Core::Notification.error(message: Default::Failure % exception.message.to_s.inspect, error: nil)
                    Ism.exitProgram(code: ISM::Core::ExitCode::PatchOperationFailure)
                end

            end

        end
        
    end

end
