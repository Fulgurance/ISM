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
            LinkRefused = "Unauthorised installer path %s crosses symbolic link %s"
            Separator = "/"
            Linker = "LDFLAGS"
            Worker = "CRYSTAL_WORKERS"
            CxxFlags = "CXXFLAGS"
            ForbiddenOptions = %w(--eval --plugin -fplugin -specs -wrapper --specs)
            CargoJobs = "CARGO_BUILD_JOBS"
            CmakeJobs = "CMAKE_BUILD_PARALLEL_LEVEL"
            ForbiddenEnvironment = %w(MAKEFLAGS GNUMAKEFLAGS MFLAGS MAKEFILES BASH_ENV ENV LD_PRELOAD LD_AUDIT)
            JobsEnvironment = [CargoJobs, CmakeJobs]
            CompilerOutput = "Compiler input or output is outside the build workspace"
            CargoAPI = "runCargoCommand"
            AutoconfAPI = "runAutoconfCommand"
            AutoreconfAPI = "runAutoreconfCommand"
            QmakeAPI = "runQmakeCommand"
            MesonAPI = "runMesonCommand"
            CmakeAPI = "runCmakeCommand"
            FrozenBuild = %w(build --release --frozen)
            Regenerate = [%w(-fiv), %w(-fi), %w(-f -i)]
            Projects = [%w(..), %w(PREFIX=/usr LIBDIR=/usr/lib ..)]
            SetupAction = "setup"
            InstallAction = "install"
            MesonActions = [%w(compile), %w(install)]
            WrapFlag = "--wrap"
            NoFallback = "--wrap-mode=nofallback"
            MesonOverrides = /\A(?:--(?:cross-file|native-file|force-fallback-for)|-D(?:wrap_mode|force_fallback_for))/
            CmakeActions = %w(--install --build)
            CmakeForbidden = /\A(?:-P|-E|-C|--|-D(?:CMAKE_(?:PROJECT_.*INCLUDE|TOOLCHAIN_FILE|MAKE_PROGRAM|.*_LAUNCHER)|FETCHCONTENT_))/i
            JobsOption = /\A(?:-j|--jobs)(?:=?([0-9]+))?\z/
            JobsPrefix = "-j"
            MakeInput = /\A(-f|-C|--file|--makefile|--directory)(?:=?(.+))?\z/
            FolderOptions = %w(-C --directory)
            Makefile = "-f"
            ChangePath = "-C"
            MakeOverride = /\A(?:SHELL|MAKE|MAKEFILES|MAKEFLAGS|GNUMAKEFLAGS|MFLAGS|\.SHELLFLAGS)[:+?!]*=/
            CheckTool = "command -v -- %s >/dev/null 2>&1"
            Operators = /[\x00\r\n`]|\$\(/
            MissingHeading = "Required command unavailable"
            MissingCommand = "#{MissingHeading}\n\n    Software        %s\n    Phase           %s\n    Command         %s\n    API             %s"
        end
    end
end
