class ISM::CommandLine

    alias Tools = Core::Worker::Default

    @analysisView : File?
    @buildOwner : Software?
    @resolvedBuild : Settings?

    def buildSettings : Settings
        @resolvedBuild || @hostSettings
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

    private def resolveBuildControls(plan)
        if @resolvedBuild
            return
        end

        effective = @hostSettings.dup

        if effective.systemCallFiltering != Tools::Disabled && !Core::CallFilter.available?
            if effective.systemCallFiltering != Tools::Automatic
                raise IO::Error.new(Core::CallFilter::Default::Unavailable)
            end

            puts Core::CallFilter::Default::Unavailable.colorize(Core::Colour::Default::Amber)
            effective.systemCallFiltering = Tools::Disabled
            effective.individualCompilationPolicies = Tools::Disabled
            effective.individualArgumentRestrictions = Tools::Disabled
        end

        if effective.filesystemIsolation == Tools::Automatic && plan.any? { |item| !item.declarative? && !item.platformRequirements.empty? }
            puts Tools::SkipFilesystem.colorize(Core::Colour::Default::Amber)
            effective.filesystemIsolation = Tools::Disabled
        end

        if effective.processIsolation == Tools::Automatic
            begin
                Core::Worker.identities
            rescue failure : IO::Error
                puts Tools::SkipProcess.colorize(Core::Colour::Default::Amber)
                effective.processIsolation = Tools::Disabled
            end
        end

        if effective.resourceRestrictions == Tools::Automatic && !File::Info.executable?(Tools::Limiter)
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
