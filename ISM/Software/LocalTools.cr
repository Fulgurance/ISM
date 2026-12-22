module ISM
    class Software
        module LocalTools
            module Default
                Section = "ALLOWEDLOCALTOOLS"
                Install = "Install"
                Deploy = "Deploy"
                Make = "Make"
                Prepare = "Prepare"
                Configure = "Configure"
                Build = "Build"
                Stage = "PrepareInstallation"
                Source = "Source"
                Script = "Script"
                ShellScript = "ShellScript"
                Shell = "/bin/sh"
                Compiler = "gcc %s -o %s"
                Setup = "EnvironmentScript"
                EnvironmentName = "Environment"
                SetupFile = "env.sh"
                Kbuild = "kBuild"
                Tools = "tools"
                Binary = "Binary"
                Guess = "ConfigGuess"
                GuessFile = "config.guess"
                Required = %w(name type location path phases)
                Fields = Required + %w(passes checksum buildPhase commands)
                Phases = [Prepare, Configure, Build, Stage]
                Commands = %w(Configure Make Bootstrap)
                Name = "name"
                Kind = "type"
                Location = "location"
                PathField = "path"
                PhaseField = "phases"
                PassField = "passes"
                BuildPhase = "buildPhase"
                CommandField = "commands"
                Checksum = "checksum"
                Item = /\A    ([a-zA-Z]+):(?: ([^\r\n]+))?\z/
                Command = /\A        ([A-Za-z]+)\z/
                Relative = /\A[A-Za-z0-9_.+-]+(?:\/[A-Za-z0-9_.+-]+)*\z/
                Triplet = /\A[A-Za-z0-9_][A-Za-z0-9_.+]*(-[A-Za-z0-9_][A-Za-z0-9_.+]*){2,5}\z/
                Invalid = "Invalid ALLOWEDLOCALTOOLS declaration"
                Rejected = "Local tool unavailable or forbidden in this phase: %s"
                Changed = "The config.guess checksum differs from the selected port"
                Failure = "Isolated config.guess failed or returned an invalid build triplet"
                Missing = "Required command unavailable for config.guess: %s"
                Timeout = "/usr/bin/timeout"
                Isolator = "/usr/bin/bwrap"
                Environment = {"PATH" => "/usr/bin:/bin", "LC_ALL" => "C", "HOME" => "/tmp", "TMPDIR" => "/tmp"}
                ScriptLimit = 262144
                OutputLimit = 192
                Isolation = ["-k", "2", "15", Isolator, "--unshare-all", "--die-with-parent", "--new-session",
                             "--cap-drop", "ALL", "--ro-bind", "/usr", "/usr", "--symlink", "usr/bin", "/bin",
                             "--symlink", "usr/lib", "/lib", "--symlink", "usr/lib64", "/lib64", "--dev", "/dev",
                             "--tmpfs", "/tmp", "--chdir", "/tmp", "--file", "0", "/tmp/config.guess",
                             "--", "/bin/sh", "/tmp/config.guess"]
            end

            alias Tool = Hash(String, String)

            def self.safeRelative(path : String) : Bool
                return Default::Relative.matches?(path) && !path.starts_with?('-') &&
                       path.split(PatchInformation::Default::Separator).none? do |part|
                           part == PatchInformation::Default::Current || part == PatchInformation::Default::Parent
                       end
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            def self.parse(lines : Array(String)?) : Hash(String, Tool)
                tools = Hash(String, Tool).new

                if !lines
                    return tools
                end

                current = Tool.new
                commands = false

                lines.each do |line|
                    if commands && (command = Default::Command.match(line))
                        current[Default::CommandField] += " " + command[1]
                        next
                    end

                    fields = Default::Item.match(line)

                    if !fields || !Default::Fields.includes?(fields[1])
                        raise ArgumentError.new(Default::Invalid)
                    end

                    key = fields[1]
                    value = fields[2]? || String.new
                    commands = key == Default::CommandField

                    if key == Default::Name
                        if tools.has_key?(value) || !PatchInformation::Default::Identifier.matches?(value)
                            raise ArgumentError.new(Default::Invalid)
                        end

                        current = Tool.new
                        tools[value] = current
                    end

                    if tools.empty? || current.has_key?(key) || (value.empty? && !commands)
                        raise ArgumentError.new(Default::Invalid)
                    end

                    current[key] = value
                end

                tools.each_value do |tool|
                    if !Default::Required.all? { |field| tool.has_key?(field) } ||
                       !Default::Relative.matches?(tool[Default::PathField]) ||
                       tool[Default::PathField].split('/').any? { |part| part == "." || part == ".." } ||
                       ![Default::Source, Default::Build].includes?(tool[Default::Location]) ||
                       ![Default::Binary, Default::Script, Default::ShellScript, Default::Setup].includes?(tool[Default::Kind]) ||
                       !(tool[Default::PhaseField].split - Default::Phases).empty?
                        raise ArgumentError.new(Default::Invalid)
                    end

                    if tool.has_key?(Default::CommandField) || tool.has_key?(Default::BuildPhase)
                        list = tool[Default::CommandField]?.try(&.split)

                        if !list || list.empty? || !(list - Default::Commands).empty? ||
                           !Default::Phases.includes?(tool[Default::BuildPhase]?)
                            raise ArgumentError.new(Default::Invalid)
                        end
                    end

                    if tool[Default::Name] == Default::Guess
                        if tool[Default::Location] != Default::Source || tool[Default::Kind] != Default::Script ||
                           tool[Default::PhaseField] != Default::Configure || File.basename(tool[Default::PathField]) != Default::GuessFile ||
                           !tool[Default::Checksum]?.try { |checksum| PatchInformation::Default::DigestPattern.matches?(checksum) }
                            raise ArgumentError.new(Default::Invalid)
                        end
                    end
                end

                return tools
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            def self.guess(script : String, checksum : String) : String
                if Digest::SHA512.hexdigest(script) != checksum.downcase
                    raise ArgumentError.new(Default::Changed)
                end

                [Default::Timeout, Default::Isolator].each do |program|
                    if !File::Info.executable?(program)
                        raise IO::Error.new(Default::Missing % program)
                    end
                end

                if LibC.geteuid == 0
                    raise IO::Error.new(Default::Failure)
                end

                output = IO::Memory.new
                process = Process.new(command: Default::Timeout, args: Default::Isolation, shell: false, clear_env: true,
                                     env: Default::Environment, input: IO::Memory.new(script), error: Process::Redirect::Close, output: Process::Redirect::Pipe)

                begin
                    IO.copy(process.output, output, Default::OutputLimit.to_i64 + 1)
                ensure
                    process.output.close
                    status = process.wait
                end
                triplet = output.to_s.chomp

                if !status.success? || output.size > Default::OutputLimit || !Default::Triplet.matches?(triplet)
                    raise IO::Error.new(Default::Failure)
                end

                return triplet
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end
        end

        @toolPhase = String.new
        @triplets = Hash(String, String).new

        def withToolPhase(*, phase : String, &)
            previous = @toolPhase
            @toolPhase = phase

            begin
                yield
            ensure
                @toolPhase = previous
            end
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        private def toolDeclaration(name : String)
            tools = LocalTools.parse(lines: @information.resources[LocalTools::Default::Section]?)
            tool = tools[name]?

            if !tool || !tool[LocalTools::Default::PhaseField].split.includes?(@toolPhase) ||
               tool[LocalTools::Default::PassField]?.try { |passes| !passes.split.includes?(@information.getEnabledPass) }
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
            script = SourceVerification.read(root: sourcePathNoChroot, path: path, limit: LocalTools::Default::ScriptLimit)

            if Digest::SHA512.hexdigest(script) != checksum.downcase
                raise ArgumentError.new(LocalTools::Default::Changed)
            end

            return @triplets[checksum] ||= LocalTools.guess(script: script, checksum: checksum)
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        def localToolPath(*, name : String) : String
            tool = toolDeclaration(name: name)

            if name == LocalTools::Default::Guess || tool[LocalTools::Default::Kind] == LocalTools::Default::Setup
                raise ArgumentError.new(LocalTools::Default::Rejected % name)
            end

            paths = [sourcePathNoChroot, sourcePath]
            relative = tool[LocalTools::Default::PathField]

            if tool[LocalTools::Default::Location] == LocalTools::Default::Build
                relative = File.join(@buildDirectoryNames[Default::MainBuildDirectoryEntry], relative)
            end

            source = File.join(paths.first, relative)
            workspaceFile(path: File.join(paths.last, relative))
            root = File.realpath(paths.first)

            executable = tool[LocalTools::Default::Kind] == LocalTools::Default::ShellScript || File::Info.executable?(source)

            if !File.file?(source) || !executable || File.realpath(source) != File.join(root, relative)
                raise ArgumentError.new(LocalTools::Default::Rejected % name)
            end

            return File.join(paths.last, relative)
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end
    end
end
