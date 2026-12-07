require "./RequiredLibraries"

Ism = ISM::CommandLine.new

begin
    if ISM::Core::Security.ranAsSuperUser
        ISM::Core::Notification.ranAsSuperUserError
        Ism.exitProgram(code: 2)
    elsif !ISM::Core::Security.ranAsMemberOfIsmGroup
        ISM::Core::Notification.notRanAsMemberOfIsmGroupError
        Ism.exitProgram(code: 3)
    else
        command = ARGV.first?
        if !command || command == ISM::Option::Help::Default::ShortText || command == ISM::Option::Help::Default::LongText
            ISM::Option::Help.new.start
        else
            if LibC.setuid(id: 0).negative?
                raise IO::Error.new(ISM::Core::Security::Default::CheckWhetherTheUidAndGidBitsAreText)
            end

            operation = ISM::Core::OperationGuard.acquire
            if !operation
                ISM::Core::Notification.operationBusy
                exit ISM::Core::OperationGuard::Default::BusyExitCode
            end

            at_exit do
                begin
                    ISM::Core::Security.restoreSystemAccess(commandLine: Ism)
                ensure
                    # Closing rather than unlocking leaves the guard held by any surviving task.
                    operation.close
                end
            end

            Ism.installEmergencyCleanup

            gidResult = LibC.setresgid(realId: ISM::Core::Security::Default::Id,
                                       effectiveId: ISM::Core::Security::Default::Id,
                                       savedId: 0)
            uidResult = LibC.setresuid(realId: ISM::Core::Security::Default::Id,
                                      effectiveId: ISM::Core::Security::Default::Id,
                                      savedId: 0)

            if gidResult.negative? || uidResult.negative?
                raise IO::Error.new(ISM::Core::Security::Default::CheckWhetherTheUidAndGidBitsAreText)
            end

            Ism.start
        end
    end
rescue error
    ISM::Error.show(className: "None",
                    functionName: "None",
                    errorTitle: "Unexpected error occured",
                    error: "The program stopped due to an unknown error",
                    information: "This error occur when #{ISM::CommandLine::Default::Name.upcase} is unable to catch the error",
                    exception: error,
                    errorCode: 1)
end
