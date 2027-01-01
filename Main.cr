require "./MainLibraries"

Ism = ISM::Error.startup do
    File.open(filename: ISM::Core::Hardening::Default::SelfPath) do |program|
        ISM::Core::Hardening.validate(input: program)
    end

    ISM::CommandLine.new
end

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

            if option.is_a?(ISM::Option::Tools::GenerateCompilationPolicy) && (request = ARGV[2]?)
                if LibC.setresgid(callerGid, callerGid, 0).negative? || LibC.setresuid(callerUid, callerUid, 0).negative?
                    raise IO::Error.new(ISM::Core::Measurement::Default::Invalid)
                end

                if Dir.exists?(request)
                    directory = File.realpath(request)
                    recipe = ISM::PatchInformation.readRegular(path: File.join(directory, "Installer.cr"))
                    policy = File.join(directory, ISM::Core::CallFilter::Default::FileName)
                    previous = if File.info?(policy, follow_symlinks: false)
                                   ISM::PatchInformation.readRegular(path: policy)
                               end

                    Ism.localRecipe = {directory, recipe, previous}
                end

                if LibC.setresuid(0, 0, 0).negative? || LibC.setresgid(0, 0, 0).negative?
                    raise IO::Error.new(ISM::Core::Measurement::Default::Invalid)
                end
            end

            if option.is_a?(ISM::Option::Tools::TestCompilationPolicy) && (argument = ARGV[3]?)
                unless argument.downcase == ISM::Core::Measurement::Default::Each || argument.downcase.starts_with?("withoption=") || argument.downcase.starts_with?("withoutoption=")
                    if LibC.setresgid(callerGid, callerGid, 0).negative? || LibC.setresuid(callerUid, callerUid, 0).negative?
                        raise IO::Error.new(ISM::Core::Measurement::Default::Invalid)
                    end

                    Ism.candidatePolicy = ISM::PatchInformation.readRegular(path: argument)

                    if LibC.setresuid(0, 0, 0).negative? || LibC.setresgid(0, 0, 0).negative?
                        raise IO::Error.new(ISM::Core::Measurement::Default::Invalid)
                    end
                end
            end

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

            if option.is_a?(ISM::Option::Tools::GenerateCompilationPolicy)
                Ism.providerIds = {callerUid, callerGid}
                ISM::Core::Security.dropToIsm
            else
                ISM::Core::Security.dropToIsm
                Ism.prepareWorkingDirectory(option, ARGV)
            end

            if readResources
                if option.is_a?(ISM::Option::Software::Search)
                    # The renderer only consumes copied values after the snapshot is ready.
                    option.releaseSnapshot = ->{
                        locks.reverse_each(&.close)
                        locks.clear
                        nil
                    }
                end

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
