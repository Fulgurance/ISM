class ISM::CommandLine

    alias Tools = Core::Worker::Default

    @buildOwner : Software?
    @resolvedBuild : Settings?

    def buildSettings : Settings
        @resolvedBuild || @hostSettings
    rescue failure
        ISM::Error.propagate(failure)
    end

    def setBuildControls(filesystem : String, processes : String, limits : String, filtering : String, individual : String)
        effective = @hostSettings.dup
        effective.filesystemIsolation = filesystem
        effective.processIsolation = processes
        effective.resourceRestrictions = limits
        effective.systemCallFiltering = filtering
        effective.individualCompilationPolicies = individual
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

    private def buildCommand(owner, script, reader, viaChroot, input, output, error)
        off = Core::Security::Policy::Default::Off
        separate = buildSettings.filesystemIsolation != off
        processes = buildSettings.processIsolation != off
        network = @hostSettings.networkIsolation != off
        limited = buildSettings.resourceRestrictions != off
        root = viaChroot ? @hostSettings.targetPath : "/"
        view = installationManager.try(&.view)
        arguments = Tools::Command.dup
        environment = Core::TaskWorkspace::Default::Environment.dup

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

        arguments.concat(["--", Default::CommandFile::Shell, "-c", reader])
        executable = Tools::Launcher

        if limited
            arguments = Tools::Limits + [executable] + arguments
            executable = Tools::Limiter
        end

        begin
            script.close_on_exec = false

            if separate
                view.not_nil!.close_on_exec = false
            end

            status = ISM::Log.run(command: executable, args: arguments, shell: false, clear_env: true,
                                  env: environment, input: input, output: output, error: error)

            if filter && (status.exit_code == Core::CallFilter::Default::BlockedStatus || (status.exit_signal? == Signal::SYS))
                raise IO::Error.new(Core::CallFilter::Default::Blocked % key)
            end

            status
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
