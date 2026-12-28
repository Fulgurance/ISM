require "./MainLibraries"

Ism = ISM::Error.startup { ISM::CommandLine.new }

begin
    if ISM::Core::Security.ranAsSuperUser
        ISM::Core::Notification.ranAsSuperUserError
        Ism.exitProgram(code: ISM::Core::ExitCode::ExecutedAsSuperUser)
    elsif !ISM::Core::Security.ranAsMemberOfAdminGroup
        ISM::Core::Notification.notRanAsMemberOfAdminGroupError
        Ism.exitProgram(code: ISM::Core::ExitCode::MissingAdminGroupMembership)
    else
        command = Ism.options.find { |item| item.matches(argument: ARGV.first?.to_s) }.try(&.longText) || ISM::CommandLine::Default::Name

        ISM::Log.start(command: command)

        option = Ism.operationOption(arguments: ARGV)

        if option
            readResources = Ism.readOperationResources(option: option)

            callerUid = LibC.getuid
            callerGid = LibC.getgid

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
                    exit ISM::Core::ExitCode::OperationBusy
                end

                locks << operation
                ISM::Core::TaskWorkspace.recover
            end

            resources = readResources || Ism.writeOperationResources(option: option, arguments: ARGV)

            resources.each do |resource|
                resourceLock = ISM::Core::OperationGuard.acquireResource(resource: resource,
                                                                         shared: !readResources.nil?,
                                                                         inherit: readResources.nil?)

                if !resourceLock
                    ISM::Core::Notification.operationBusy(resource: resource)
                    exit ISM::Core::ExitCode::OperationBusy
                end

                locks << resourceLock
            end

            Ism.installEmergencyCleanup

            if option.is_a?(ISM::Option::Tools::CompileDependencies) || option.is_a?(ISM::Option::Tools::GenerateCompilationPolicy)
                # A provider's output path must be writable by the caller.
                if LibC.setresgid(callerGid, callerGid, callerGid).negative? || LibC.setresuid(callerUid, callerUid, callerUid).negative?
                    raise IO::Error.new(ISM::Core::Security::Default::CheckWhetherTheUidAndGidBitsAreText)
                end
            else
                ISM::Core::Security.dropToIsm
                Ism.prepareWorkingDirectory(option, ARGV)
            end

            if readResources
                Ism.startReadOnly(option: option)
            else
                Ism.start(option: option)
            end
        end
    end
rescue error
    ISM::Error.show(className: ISM::CommandLine.name,
                    functionName: ISM::Error::Default::Main,
                    errorTitle: ISM::Error::Default::Unexpected,
                    error: ISM::Error::Default::Unknown,
                    information: ISM::Error::Default::Handler % {__FILE__, __LINE__},
                    exception: error,
                    errorCode: ISM::Core::ExitCode::ExecutionFailure)
end
