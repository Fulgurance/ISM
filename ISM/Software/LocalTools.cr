module ISM
    class Software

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
