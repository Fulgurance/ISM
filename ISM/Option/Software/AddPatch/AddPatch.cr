module ISM

    module Option

        class Software

            class AddPatch < CommandLine::Option

                module Default

                    ShortText = "-ap"
                    LongText = "addpatch"
                    Description = "Add a local .patch file and its matching .inf descriptor for this version."
                    Usage = "#{CommandLine::Default::Name} software [softwarename-version] addpatch [patchpath]"
                    Examples = Array(String){"#{CommandLine::Default::Name} software Python-3.13.0 addpatch ./Fix.patch"}
                    Failure = "Patch operation failed. %s"
                    Text1 = "Adding patch "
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
                    Ism.addPatch(path: ARGV[3], software: software)
                    Core::Notification.runningProcess("#{Default::Text1}#{ARGV[3]}#{Default::Text2}#{software.colouredFullVersionName}")
                rescue exception : ISM::PatchInformation::AdvisoryError
                    Core::Notification.error(title: exception.title, message: exception.message.to_s, action: exception.action, error: nil)
                    Ism.exitProgram(code: ISM::Core::ExitCode::PatchOperationFailure)
                rescue exception
                    Core::Notification.error(message: Default::Failure % exception.message.to_s.inspect, error: nil)
                    Ism.exitProgram(code: ISM::Core::ExitCode::PatchOperationFailure)
                end

            end

        end
        
    end

end
