module ISM

    module Core

        module Security

            # Applies to the compiler, its macros and every subsequent installation child.
            # This limits exec transitions. Existing saved IDs are unaffected.
            def self.restrictInstallation
                if LibC.restrictExec(Default::SetNoNewPrivileges, 1, 0, 0, 0).negative?
                    raise RuntimeError.from_errno("Cannot restrict installation children")
                end
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            # Drops the task to the service account while retaining saved root credentials.
            def self.dropToIsm
                if LibC.clearGroups(0, Pointer(LibC::UidT).null).negative?
                    raise RuntimeError.from_errno("Cannot clear supplementary groups")
                end

                gidResult = LibC.setresgid(realId: Default::Id, effectiveId: Default::Id, savedId: 0)

                if gidResult.negative?
                    raise IO::Error.new(Default::CheckWhetherTheUidAndGidBitsAreText)
                end

                uidResult = LibC.setresuid(realId: Default::Id, effectiveId: Default::Id, savedId: 0)

                if uidResult.negative?
                    raise IO::Error.new(Default::CheckWhetherTheUidAndGidBitsAreText)
                end
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            def self.runAsSuperUser(validCondition = true, propagate = false, &)
                # A nested or unelevated command keeps its caller's credentials.
                if !validCondition || LibC.geteuid == 0
                    return yield
                end

                uidResult = LibC.setresuid( realId: 0,
                                            effectiveId: 0,
                                            savedId: Default::Id)
                gidResult = LibC.setresgid( realId: 0,
                                            effectiveId: 0,
                                            savedId: Default::Id)

                if uidResult.negative? || gidResult.negative?
                    ISM::Error.show(className: "ISM::Core::Security",
                                    functionName: "runAsSuperUser",
                                    errorTitle: "Privilege escalation failure",
                                    error: ISM::Core::Security::Default::CheckWhetherTheUidAndGidBitsAreText)
                end

                begin
                    yield
                ensure
                    dropToIsm
                end

                rescue exception
                    if propagate
                        raise exception
                    end
                    ISM::Error.report(exception)
            end

            def self.ranAsSuperUser : Bool
                return (LibC.getuid == 0)

                rescue exception
                    ISM::Error.report(exception)
            end

            def self.member?(line : String, name : String, primary : String) : Bool
                fields = line.chomp.split(':')

                unless fields.size == 4 && fields[0] == Default::AdminGroup && fields[2] == Default::AdminId.to_s
                    return false
                end
                name != CommandLine::Default::Name && !name.empty? &&
                    (primary == fields[2] || fields[3].split(',').includes?(name))
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            def self.ranAsMemberOfAdminGroup : Bool
                if LibC.getuid == Default::Id
                    return false
                end

                user = System::User.find_by(id: LibC.getuid.to_s)
                groups = File.read_lines(filename: Default::GroupFile).select do |line|
                    fields = line.split(':')

                    fields.first == Default::AdminGroup || fields[2]? == Default::AdminId.to_s
                end

                groups.size == 1 && member?(line: groups.first, name: user.username, primary: LibC.getgid.to_s)

                rescue exception
                    ISM::Error.report(exception)
            end

            def self.changeFileMode(path : String, mode : String)
                File.chmod( path: path,
                            permissions: mode.to_i(8))

                rescue exception
                    ISM::Error.report(exception,
                                      message: (ISM::Core::Security::Default::FailedToSetPermissionsOnText % {mode, path}))
            end

            def self.changeFileOwner(path : String, user : String, group : String)
                uid = (user.to_i? ? System::User.find_by(id: user).id.to_i : System::User.find_by(name: user).id.to_i)
                gid = (group.to_i? ? System::Group.find_by(id: group).id.to_i : System::Group.find_by(name: group).id.to_i)

                File.chown( path: path,
                            uid: uid,
                            gid: gid)

                rescue exception
                    ISM::Error.report(exception,
                                      message: ISM::Error::Default::ChangeOwnerFailure % {path, user, group})
            end

            # Use explicit paths because recursive chattr may hide errors from individual files.
            # Example: a symlink in usr/bin must never change an unrelated target.
            private def self.setDirectorySystemAccess(commandLine : CommandLine::Context, directory : String, locked : Bool,
                                                      guard : Software::SecurityMetadata::MountGuard) : Int32
                pending = [directory]
                paths = Array(String).new
                bytes = 0
                changed = 0

                until pending.empty?
                    path = pending.pop

                    if !guard.allowsMetadata?(path: path)
                        next
                    end

                    info = File.info(path, follow_symlinks: false)

                    if info.directory?
                        Dir.each_child(path) do |child|
                            pending << File.join(path, child)
                        end
                    elsif !info.file?
                        next
                    end

                    paths << path
                    bytes += path.bytesize + 1

                    if bytes >= Default::AttributeBatchBytes
                        changed += applyAttributes(commandLine: commandLine, paths: paths, locked: locked)
                        paths.clear
                        bytes = 0
                    end
                end

                if !paths.empty?
                    changed += applyAttributes(commandLine: commandLine, paths: paths, locked: locked)
                end

                return changed
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            # Accept only identified unsupported operations. Permission errors and unknown failures are fatal.
            private def self.applyAttributes(commandLine : CommandLine::Context, paths : Array(String), locked : Bool) : Int32
                diagnostics = IO::Memory.new
                mode = locked ? "+i" : "-i"

                status = commandLine.hostMaintenance(executable: Default::AttributeCommand,
                                                      arguments: [mode] + paths, error: diagnostics)

                if status.success?
                    return paths.size
                end

                detail = diagnostics.to_s.strip

                if status.exit_code? == ExitCode::Chattr::ExecutionFailure && !detail.empty?
                    skipped = Set(String).new

                    detail.each_line do |line|
                        match = Default::UnsupportedAttribute.match(line)

                        if !match || !paths.includes?(match[1]) || !skipped.add?(match[1])
                            raise IO::Error.new(Default::ProtectionFailed % {paths.first, detail})
                        end
                    end

                    return paths.size - skipped.size
                end

                raise IO::Error.new(Default::ProtectionFailed % {paths.first, "#{status} #{detail}"})
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            # Finish the other directories after a failure so that a relock still covers them.
            def self.setSystemAccess(commandLine : CommandLine::Context, locked : Bool, explicitRequest : Bool = false)
                root = File.realpath(commandLine.hostSettings.targetPath)
                guard = Software::SecurityMetadata::MountGuard.new(root: root)
                failures = Array(String).new
                available = 0

                runAsSuperUser do
                    usr = File.join(root, "usr")

                    if File.symlink?(usr)
                        raise IO::Error.new(Default::UnsafeSystemDirectory % usr)
                    end

                    Default::ProtectedDirectories.each do |target|
                        directory = File.join(root, target)

                        begin
                            begin
                                info = File.info(directory, follow_symlinks: false)
                            rescue File::NotFoundError
                                next
                            end

                            if info.symlink?
                                next
                            end

                            if !info.directory? || !guard.allowsMetadata?(path: directory)
                                failures << Default::ProtectionUnavailable % directory
                                next
                            end

                            count = setDirectorySystemAccess(commandLine: commandLine, directory: directory,
                                                             locked: locked, guard: guard)

                            if count.zero?
                                message = Default::ProtectionUnavailable % directory

                                if explicitRequest
                                    failures << message
                                else
                                    Notification.runningSubProcess(message)
                                end
                            end

                            available += count
                        rescue exception
                            failures << "#{directory} #{exception.message}"
                        end
                    end
                end

                if explicitRequest && available.zero? && failures.empty?
                    failures << Default::MissingProtectionTargets
                end

                if !failures.empty?
                    raise IO::Error.new(failures.join("\n"))
                end
            rescue exception
                ISM::Error.report(exception,
                                  message: Default::CouldNotChangeSystemAccessText,
                                  title: Default::ExecutionFailureTitle,
                                  code: ExitCode::SystemAccessFailure)
            end

            # Locks the protected system directories under the configured root.
            # Example: ISM calls this after installing software.
            def self.lockSystemAccess(commandLine : CommandLine::Context)
                setSystemAccess(commandLine: commandLine, locked: true)
                commandLine.systemAccessNeedsRestore = false

                rescue exception
                    ISM::Error.report(exception)
            end

            # Unlocks the protected system directories under the configured root.
            # Example: ISM calls this before writing installed software.
            def self.unlockSystemAccess(commandLine : CommandLine::Context)
                commandLine.systemAccessNeedsRestore = true
                setSystemAccess(commandLine: commandLine, locked: false)

                rescue exception
                    ISM::Error.report(exception)
            end

            # Relocks only if this process started temporarily unlocking the system.
            # An explicit security unlock remains in effect until an explicit lock or an installation.
            def self.restoreSystemAccess(commandLine : CommandLine::Context)
                if commandLine.systemAccessNeedsRestore
                    commandLine.systemAccessNeedsRestore = false
                    lockSystemAccess(commandLine: commandLine)
                end
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

        end
    end
end
