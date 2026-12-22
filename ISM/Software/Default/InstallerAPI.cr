module ISM
    class Software
        module Default
            Work = :work
            Source = :source
            Build = :build
            Staged = :staged
            AllowedGlob = /\A[\/\w+.,{}*@:-]+\z/
            RootLinks = {"Glibc" => "ld-linux-x86-64.so.2", "Musl" => "ld-musl-x86_64.so.1"}
            LoaderLink = "/lib64/ld-lsb-x86-64.so.3"
            Write = "printf '%%s\\n' %s > %s"
            Unexpected = "Installer file operation failed at %s"
            Wildcard = '*'
            Refused = "Unauthorised installer path or operation"
            Separator = "/"
            KbuildPaths = {"KBUILD_PATH" => "kBuild", "KBUILD_DEVTOOLS" => "tools", "PATH_KBUILD" => "kBuild", "PATH_DEVTOOLS" => "tools"}
            Linker = "LDFLAGS"
            Worker = "CRYSTAL_WORKERS"
            CxxFlags = "CXXFLAGS"
            ForbiddenOptions = %w(--eval --plugin -fplugin -specs -wrapper --specs)
            MakeExecutable = "make"
            BuildFlag = "-E"
            CheckTool = "command -v -- %s >/dev/null 2>&1"
            Operators = /[\x00\r\n`]|\$\(/
            MissingHeading = "Required command unavailable"
            MissingCommand = "#{MissingHeading}\n\n    Software        %s\n    Phase           %s\n    Command         %s\n    API             %s"
        end
    end
end
