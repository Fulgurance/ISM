module ISM::CommandLine::Context

    alias Tools = Core::Worker::Default

    @analysisView : File?
    @buildOwner : Software?
    @resolvedBuild : Settings?

    def authoriseMount(root : String)
        if @buildOwner || root == "/" || File.realpath(path: @hostSettings.targetPath) != root
            raise IO::Error.new(Tools::Invalid)
        end
    rescue failure
        ISM::Error.propagate(failure)
    end

    def prepareMountDirectory(root : String, target : String)
        shared = target == Software::ChrootMounts::Default::SharedMemory

        if @buildOwner || root == "/" || File.realpath(path: @hostSettings.targetPath) != root ||
           (!shared && !Software::ChrootMounts::Default::TopLevel.includes?(target))
            raise IO::Error.new(Tools::Invalid)
        end

        mode = shared ? Software::ChrootMounts::Default::SharedMode : Software::ChrootMounts::Default::MountMode

        Core::Security.runAsSuperUser(propagate: true) do
            Core::Linux::Filesystem.createMountDirectory(path: File.join(root, target), mode: mode)
        end
    rescue failure
        ISM::Error.propagate(failure)
    end

    def buildSettings : Settings
        @resolvedBuild || @hostSettings
    rescue failure
        ISM::Error.propagate(failure)
    end

    property measurementReason = String.new
    @dependencyDecision : Core::Security::Resolution::Decision?

    def resetDependencyDecision
        @dependencyDecision = nil
    rescue failure
        ISM::Error.propagate(failure)
    end

    def dependencyDecision(settings, cache : String? = nil, acl = false, attributes = false)
        rules = Core::Security::Resolution.parse(data: settings.fallbackRules)
        previous = @dependencyDecision
        format = String.new
        attachment = String.new
        explanation = String.new

        if previous && (previous.missing.empty? || [Core::Security::Policy::Default::FsFiles, Core::Security::Policy::Default::Fuse].includes?(previous.selected.name))
            rules.preferred[Core::Security::Policy::Default::Integrity] = previous.selected.name
        end

        decision = Core::Security::Resolution.resolve(name: Core::Security::Policy::Default::Integrity,
            state: settings.dependencyIntegrity, rules: rules) do |method|
            reason = Core::Security::Resolution.unavailable(method: method, settings: settings)

            unless reason
                reason = Core::Security.runAsSuperUser(propagate: true) do
                    problem = Integrity::DependencyIntegrity.unavailable(method: method, cache: cache)

                    if method == Core::Security::Policy::Default::Fuse && attributes
                        problem = Core::Linux::Fuse::Default::Attributes
                    end

                    if !problem && method != Core::Security::Policy::Default::Fuse && method != Core::Security::Policy::Default::Copy && method != Core::Security::Policy::Default::FsFiles
                        attachment, format, explanation = Integrity::DependencyIntegrity.attachment(method: method, rules: rules, previous: previous, acl: acl)

                        if attachment.empty?
                            problem = explanation
                        end
                    end

                    problem
                end
            end

            reason
        end

        if decision.selected.name != Core::Security::Policy::Default::Fuse && decision.selected.name != Core::Security::Policy::Default::Copy && decision.selected.name != Core::Security::Policy::Default::FsFiles
            decision = decision.copy_with(attachment: attachment, format: format, reason: [decision.reason, explanation].reject(&.empty?).join(", "))
        end

        if previous && previous.selected.name == decision.selected.name && previous.attachment == decision.attachment && previous.format == decision.format
            return previous
        end

        if cache || decision.selected.name == Core::Security::Policy::Default::Copy
            if previous && !decision.missing.empty?
                raise IO::Error.new(Integrity::Default::ImageUnavailable)
            end

            Core::Display.heading(text: Core::Security::Policy::Default::SelectedMethod)
            puts "    #{[decision.selected.name, decision.format, decision.attachment].reject(&.empty?).join(" / ")}"

            unless decision.reason.empty?
                puts "    #{decision.reason}".colorize(Core::Colour::Default::Amber)
            end

            unless decision.missing.empty?
                message = decision.selected.name == Core::Security::Policy::Default::Fuse ? Core::Security::Policy::Default::FuseNote : decision.selected.name == Core::Security::Policy::Default::FsFiles ? Core::Security::Policy::Default::ReducedFiles : Core::Security::Policy::Default::ReducedCopy

                puts message.colorize(Core::Colour::Default::Amber)
            end

            @dependencyDecision = decision
        end

        decision
    rescue failure
        ISM::Error.propagate(failure)
    end

    private def implementationEvidence(dependencySession)
        details = [] of String

        if dependencySession && dependencySession.view
            details << dependencySession.implementation

            unless dependencySession.attachment.empty?
                details << dependencySession.format
                details << dependencySession.attachment
            end

            if decision = @dependencyDecision
                unless decision.reason.empty?
                    details << decision.reason
                end
            end
        end

        unless measurementBackend.empty?
            details << measurementBackend

            unless measurementReason.empty?
                details << measurementReason
            end
        end

        details.empty? ? Core::Security::Policy::Default::None : details.join(", ")
    rescue failure
        ISM::Error.propagate(failure)
    end

    getter measurementBackend = String.new

    def setBuildControls(filesystem : String, processes : String, limits : String, filtering : String, individual : String, restrictions : String, measurement : String, backend : String)
        effective = @hostSettings.dup
        effective.filesystemIsolation = filesystem
        effective.processIsolation = processes
        effective.resourceRestrictions = limits
        effective.systemCallFiltering = filtering
        effective.individualCompilationPolicies = individual
        effective.individualArgumentRestrictions = restrictions
        effective.compilationMeasurement = measurement
        @measurementBackend = backend
        @resolvedBuild = effective
    rescue failure
        ISM::Error.propagate(failure)
    end

    private def checkReduction(settings, index, reason)
        labels = Core::Security::Policy::Default::Names
        rules = Core::Security::Resolution.parse(data: settings.fallbackRules)
        state = Core::Security::Policy.values(settings: settings)[index]

        if state == Tools::Disabled
            return
        end

        unless state == Tools::Automatic && rules.fallback(name: labels[index]) == Core::Security::Policy::Default::ReducedMode
            raise IO::Error.new(Core::Security::Policy::Default::ReductionDenied % {labels[index], reason})
        end
    rescue failure
        ISM::Error.propagate(failure)
    end

    private def resolveBuildControls(plan)
        if @resolvedBuild
            return
        end

        effective = @hostSettings.dup

        if effective.systemCallFiltering != Tools::Disabled && !Core::CallFilter.available?
            (10..12).each do |index|
                checkReduction(settings: effective, index: index, reason: Core::CallFilter::Default::Unavailable)
            end

            puts Core::CallFilter::Default::Unavailable.colorize(Core::Colour::Default::Amber)
            effective.systemCallFiltering = Tools::Disabled
            effective.individualCompilationPolicies = Tools::Disabled
            effective.individualArgumentRestrictions = Tools::Disabled
        end

        if effective.filesystemIsolation == Tools::Automatic && plan.any? { |item| !item.declarative? && !item.platformRequirements.empty? }
            checkReduction(settings: effective, index: 6, reason: Tools::SkipFilesystem)
            puts Tools::SkipFilesystem.colorize(Core::Colour::Default::Amber)
            effective.filesystemIsolation = Tools::Disabled
        end

        if effective.processIsolation == Tools::Automatic
            begin
                Core::Worker.identities
            rescue failure : Core::Worker::MissingRange
                checkReduction(settings: effective, index: 7, reason: Tools::SkipProcess)
                puts Tools::SkipProcess.colorize(Core::Colour::Default::Amber)
                effective.processIsolation = Tools::Disabled
            end
        end

        if effective.resourceRestrictions == Tools::Automatic && !File::Info.executable?(Tools::Limiter)
            if File.exists?(Tools::Limiter)
                raise IO::Error.new(Tools::SkipLimits)
            end

            checkReduction(settings: effective, index: 9, reason: Tools::SkipLimits)
            puts Tools::SkipLimits.colorize(Core::Colour::Default::Amber)
            effective.resourceRestrictions = Tools::Disabled
        end

        @measurementBackend = Core::Measurement.resolve(state: effective.compilationMeasurement)

        if @measurementBackend.empty?
            effective.compilationMeasurement = Tools::Disabled
        end

        @resolvedBuild = effective
    rescue failure
        ISM::Error.propagate(failure)
    end

    def withBuildCommands(owner : Software, &)
        previous = @buildOwner
        @buildOwner = owner

        begin
            yield
        ensure
            @buildOwner = previous
        end
    rescue failure
        ISM::Error.propagate(failure)
    end

    private def remapWorkspace(value : String, owner : Software)
        value.gsub(owner.stagingPath, Tools::Stage).gsub(owner.workspacePath, Tools::Workspace)
    rescue failure
        ISM::Error.propagate(failure)
    end

    private def buildCommand(owner, program, directory, variables, viaChroot, input, output, error)
        off = Core::Security::Policy::Default::Off
        separate = buildSettings.filesystemIsolation != off
        processes = buildSettings.processIsolation != off
        network = buildSettings.networkIsolation != off
        limited = buildSettings.resourceRestrictions != off
        root = viaChroot ? @hostSettings.targetPath : "/"
        view = @analysisView || installationManager.try(&.view)
        arguments = Tools::Command.dup
        environment = variables.dup

        if LibC.geteuid == 0
            raise IO::Error.new(Tools::Invalid)
        end

        if separate
            unless view && Dir.exists?(owner.hostWorkspacePath)
                raise IO::Error.new(Tools::MissingView)
            end

            arguments.concat(["--ro-bind-fd", view.fd.to_s, "/", "--tmpfs", "/workspace", "--tmpfs", "/tmp", "--dev", "/dev"])
            arguments.concat(["--bind", owner.hostWorkspacePath, Tools::Workspace])

            if Dir.exists?(owner.stagingPathNoChroot)
                arguments.concat(["--bind", owner.stagingPathNoChroot, Tools::Stage])
            end

            directory = remapWorkspace(value: directory, owner: owner)
            program = program.map { |value| remapWorkspace(value: value, owner: owner) }
            environment.transform_values! { |value| remapWorkspace(value: value, owner: owner) }
            environment["HOME"] = Tools::PrivateHome
        else
            arguments.concat(["--bind", root, "/"])
        end

        if owner.protectSources? && Dir.exists?(owner.hostSourcePath)
            destination = separate ? remapWorkspace(value: owner.sourcePath, owner: owner) : owner.sourcePath

            arguments.concat(["--ro-bind", owner.hostSourcePath, destination])
        end

        if processes
            arguments.concat(Tools::Processes)
        elsif separate
            arguments.concat(["--proc", "/proc"])
        end

        if network
            arguments << "--unshare-net"
        end

        filter = nil
        key = owner.commandKey

        if buildSettings.systemCallFiltering != off
            calls = case key
                    when Core::CallFilter::Default::Probe
                        Core::CallFilter::Default::Lookup
                    when Core::CallFilter::Default::Internal
                        Core::CallFilter::Default::Workspace
                    else
                        Core::CallFilter.authorised(grants: owner.information.compilationGrants, key: key)
                    end

            filter = Core::CallFilter.attach(arguments: arguments, calls: calls)
        end

        environment.each do |key, value|
            arguments.concat(["--setenv", key, value])
        end

        arguments.concat(["--chdir", directory, "--"]).concat(program)
        executable = Tools::Launcher

        if limited
            arguments = Tools::Limits + [executable] + arguments
            executable = Tools::Limiter
        end

        begin
            if separate
                view.not_nil!.close_on_exec = false
            end

            Core::Worker.supervise(owner: owner, key: key, executable: executable, arguments: arguments, input: input,
                                   output: output, error: error, filtered: !filter.nil?)
        ensure
            filter.try(&.close)

            if separate
                view.not_nil!.close_on_exec = true
            end
        end
    rescue failure
        ISM::Error.propagate(failure)
    end

end
