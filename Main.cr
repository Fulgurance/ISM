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
        option = Ism.operationOption(arguments: ARGV)
        if !command || command == ISM::Option::Help::Default::ShortText || command == ISM::Option::Help::Default::LongText
            ISM::Option::Help.new.start
        elsif option && (!option.options.empty? || option.is_a?(ISM::Option::Tools))
            option.showHelp
        else
            readResources = Ism.readOperationResources(option: option)

            if LibC.setuid(id: 0).negative?
                raise IO::Error.new(ISM::Core::Security::Default::CheckWhetherTheUidAndGidBitsAreText)
            end

            locks = Array(File).new

            at_exit do
                begin
                    if !readResources
                        ISM::Core::Security.restoreSystemAccess(commandLine: Ism)
                    end
                ensure
                    # A surviving generated task keeps its inherited writer descriptors.
                    locks.reverse_each do |lock|
                        lock.close
                    end
                end
            end

            if !readResources
                operation = ISM::Core::OperationGuard.acquire
                if !operation
                    ISM::Core::Notification.operationBusy
                    exit ISM::Core::OperationGuard::Default::BusyExitCode
                end

                locks << operation
            end

            resources = readResources || Ism.writeOperationResources(option: option, arguments: ARGV)
            resources.each do |resource|
                resourceLock = ISM::Core::OperationGuard.acquireResource(resource: resource,
                                                                         shared: !readResources.nil?,
                                                                         inherit: readResources.nil?)
                if !resourceLock
                    ISM::Core::Notification.operationBusy(resource: resource)
                    exit ISM::Core::OperationGuard::Default::BusyExitCode
                end

                locks << resourceLock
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

            if readResources && option
                Ism.startReadOnly(option: option)
            else
                Ism.start
            end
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
