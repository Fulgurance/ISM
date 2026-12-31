module ISM

    class Software

        @toolPhase = String.new
        getter generatedTools = Hash(String, String).new
        @triplets = Hash(String, String).new

        @phaseJobs : String?
        @phaseLinker : String?

        def warnLinker
            if driver = @phaseLinker
                reference = BuildRequirements.linkers(software: @information, recommended: true)[@toolPhase]

                if driver != reference
                    event = BuildRequirements::Default::WarningEvent + driver + BuildRequirements::Default::Separator + reference

                    Core::InstallationOutput.signalTaskNotification(event: event)
                end
            end
        rescue failure
            ISM::Error.propagate(failure)
        end

        def buildJobs
            @phaseJobs || Core::Parallelism.resolve(settings: Ism.jobSettings)
        rescue failure
            ISM::Error.propagate(failure)
        end

        def withToolPhase(*, phase : String, &)
            previousLinker = @phaseLinker
            @phaseLinker = nil
            previousJobs = @phaseJobs
            previous = @toolPhase
            @toolPhase = phase
            @commandOccurrences.clear
            @commandKey = String.new

            begin
                if LocalTools::Default::Phases.includes?(phase)
                    generated = LocalTools.parse(@information.resources[LocalTools::Default::Section]?).values.select do |entry|
                        entry[LocalTools::Default::BuildPhase]? == phase &&
                            (!entry.has_key?(LocalTools::Default::PassField) ||
                             BuildRequirements.list(value: entry[LocalTools::Default::PassField]).includes?(@information.getEnabledPass))
                    end

                    verifyHandoff

                    rules = BuildRequirements.active(software: @information, phase: phase)
                    @phaseLinker = BuildRequirements.linkers(software: @information)[phase]?

                    if driver = @phaseLinker
                        if driver != BuildRequirements::Default::Reference
                            BuildRequirements.verify(driver: driver)
                        end
                    end

                    @phaseJobs = Core::Parallelism.resolve(settings: Ism.jobSettings, rules: rules)

                    generated.each do |entry|
                        physical = workspaceFile(path: toolLocation(entry))

                        if File.info?(physical, follow_symlinks: false)
                            raise ArgumentError.new(LocalTools::Default::UnexpectedTool)
                        end
                    end

                    Ism.withBuildCommands(owner: self) { yield }

                    recordHandoff

                    generated.each do |entry|
                        physical = workspaceFile(path: toolLocation(entry))

                        if !File.file?(physical) || !File::Info.executable?(physical)
                            raise ArgumentError.new(LocalTools::Default::UnexpectedTool)
                        end

                        @generatedTools[entry[LocalTools::Default::Name]] = InstallationCheckpoint.digest(physical)
                    end
                else
                    yield
                end
            rescue failure
                if Ism.buildSettings.retainFailedWorkspaces && @ownedAttempt && !@preserveEvidence
                    retained = hostWorkspacePath + Default::Retained
                    File.rename(old_filename: hostWorkspacePath, new_filename: retained)
                    File.delete?(hostWorkspacePath + Default::Sidecar)
                    STDERR.puts(Default::RetainedMessage % retained)
                else
                    removeAttempt
                end

                ISM::Error.propagate(failure)
            ensure
                @phaseLinker = previousLinker
                @phaseJobs = previousJobs
                @toolPhase = previous
            end
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        private def toolDeclaration(name : String)
            tools = LocalTools.parse(lines: @information.resources[LocalTools::Default::Section]?)
            tool = tools[name]?

            if !tool || !BuildRequirements.list(value: tool[LocalTools::Default::PhaseField]).includes?(@toolPhase) ||
               tool[LocalTools::Default::PassField]?.try { |passes| !BuildRequirements.list(value: passes).includes?(@information.getEnabledPass) }
                raise ArgumentError.new(LocalTools::Default::Rejected % name)
            end

            return tool
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        def getLocalToolOutput(*, name : String) : String
            tool = toolDeclaration(name: name)

            if name != LocalTools::Default::Guess
                raise ArgumentError.new(LocalTools::Default::Rejected % name)
            end

            path = tool[LocalTools::Default::PathField]
            checksum = tool[LocalTools::Default::Checksum]
            script = SourceVerification.read(root: hostSourcePath, path: path, limit: LocalTools::Default::ScriptLimit)

            if Digest::SHA512.hexdigest(script) != checksum.downcase
                raise ArgumentError.new(LocalTools::Default::Changed)
            end

            return @triplets[checksum] ||= LocalTools.guess(script: script, checksum: checksum, grants: information.compilationGrants, key: "#{@toolPhase.upcase}/#{name}")
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        private def matchesSequence(sequence : String, values : Array(String)) : Bool
            if sequence.includes?(LocalTools::Default::TripletToken) && @triplets.empty?
                return false
            end

            expanded = sequence.gsub(LocalTools::Default::Placeholder) do |_, field|
                value = case field[1]
                        when "version"            then version
                        when "versionName"        then versionName
                        when "versionFamily"      then versionFamily
                        when "majorVersion"       then majorVersion.to_s
                        when "systemName"         then systemName
                        when "targetPath"           then targetPath
                        when "toolsPath"          then toolsPath
                        when "buildPath"          then buildPath
                        when "workspacePath"      then workspacePath
                        when "stagedPath"         then stagedPath
                        when "buildJobs"          then buildJobs
                        when "targetTriplet" then targetTriplet
                        when "python"             then get(variable: LocalTools::Default::PythonVariable)
                        when "triplet"            then getLocalToolOutput(name: LocalTools::Default::Guess)
                        when "multilibList"
                            values.map(&.split('=').last).find { |item| LocalTools::Default::ArchList.includes?(item) } || String.new
                        when "glibcVersion"
                            values.map(&.split('=').last).find { |item| LocalTools::Default::VersionValue.matches?(item) } || String.new
                        else
                            raise ArgumentError.new(LocalTools::Default::InvalidRule)
                        end

                if value.empty? || value.includes?(LocalTools::Default::OpenChoice)
                    raise ArgumentError.new(LocalTools::Default::InvalidRule)
                end

                value
            end

            return LocalTools.matchArguments(expanded, values)
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        private def toolLocation(tool : LocalTools::Tool) : String
            relative = tool[LocalTools::Default::PathField]

            if tool[LocalTools::Default::Location] == LocalTools::Default::Build
                return File.join(buildPath, relative)
            end

            return File.join(activeSourcePath, relative)
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        def localToolPath(*, name : String) : String
            tool = toolDeclaration(name: name)
            path = toolLocation(tool)
            physical = workspaceFile(path: path)
            executable = tool.has_key?(LocalTools::Default::Interpreter) ||
                         tool[LocalTools::Default::Kind] == LocalTools::Default::ShellScript || File::Info.executable?(physical)

            if name == LocalTools::Default::Guess || !File.file?(physical) || !executable ||
               !File.realpath(physical).starts_with?(File.realpath(workspaceFile(path: tool[LocalTools::Default::Location] == LocalTools::Default::Build ? buildPath : activeSourcePath)) + Default::Separator)
                raise ArgumentError.new(LocalTools::Default::Rejected % name)
            end

            if tool.has_key?(LocalTools::Default::BuildPhase) && @generatedTools[name]? != InstallationCheckpoint.digest(physical)
                raise ArgumentError.new(LocalTools::Default::UnexpectedTool)
            end

            return path
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end
    end
end
