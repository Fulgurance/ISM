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
        end
    end
end
