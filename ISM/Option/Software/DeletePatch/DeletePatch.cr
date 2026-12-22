module ISM
    module Option
        class Software
            class DeletePatch < CommandLine::Option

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
                    Core::Interface.result(title: Default::Heading, label: Default::Label, value: ARGV[3], status: Default::Status, negative: true, software: Core::Interface.softwareLabel(software: software))
                rescue exception
                    Core::Notification.error(message: Default::Failure % exception.message.to_s.inspect, error: nil)
                    Ism.exitProgram(code: ISM::Core::ExitCode::PatchOperationFailure)
                end

            end
        end
    end
end
