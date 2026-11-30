module ISM

    module Core

        module Security

            module Default

                Id = 250

            end

            def self.runAsSuperUser(validCondition = true, &)
                if validCondition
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
                                        error: "Check whether the uid and gid bits are set.")
                    end
                end

                begin
                    yield
                ensure
                    #We ensure we exit without superuser access
                    LibC.setresuid( realId: Default::Id,
                                    effectiveId: Default::Id,
                                    savedId: 0)
                    LibC.setresgid( realId: Default::Id,
                                    effectiveId: Default::Id,
                                    savedId: 0)
                end

                rescue exception
                    ISM::Error.show(className: "ISM::Core::Security",
                                    functionName: "runAsSuperUser",
                                    errorTitle: "Execution failure",
                                    error: "Failed to execute the function",
                                    exception: exception)
            end

            def self.ranAsSuperUser : Bool
                return (LibC.getuid == 0)

                rescue exception
                    ISM::Error.show(className: "ISM::Core::Security",
                                    functionName: "ranAsSuperUser",
                                    errorTitle: "Execution failure",
                                    error: "Failed to execute the function",
                                    exception: exception)
            end

            def self.ranAsMemberOfIsmGroup : Bool
                groupSystemFile = Core::Security.runAsSuperUser {
                    File.read_lines("/etc/group")
                }

                groupSystemFile.each do |line|
                    userName = System::User.find_by(id: LibC.getuid.to_s).username

                    if line.starts_with?(CommandLine::Default::Name) && (line.includes?(userName) || userName == CommandLine::Default::Name)
                        return true
                    end
                end

                return false


                rescue exception
                    ISM::Error.show(className: "ISM::Core::Security",
                                    functionName: "ranAsMemberOfIsmGroup",
                                    errorTitle: "Execution failure",
                                    error: "Failed to execute the function",
                                    exception: exception)
            end

            def self.changeFileMode(path : String, mode : String)
                File.chmod( path: path,
                            permissions: mode.to_i(8))

                rescue exception
                    ISM::Error.show(className: "ISM::Core::Security",
                                    functionName: "changeFileMode",
                                    errorTitle: "Execution failure",
                                    error: "Failed to set permissions #{mode} on #{path}",
                                    exception: exception)
            end

            def self.changeFileOwner(path : String, user : String, group : String)
                uid = (user.to_i? ? System::User.find_by(id: user).id.to_i : System::User.find_by(name: user).id.to_i)
                gid = (group.to_i? ? System::Group.find_by(id: group).id.to_i : System::Group.find_by(name: group).id.to_i)

                File.chown( path: path,
                            uid: uid,
                            gid: gid)

                rescue exception
                    ISM::Error.show(className: "ISM::Core::Security",
                                    functionName: "changeFileOwner",
                                    errorTitle: "Execution failure",
                                    error: "Failed to change the owner of #{path} to #{user}:#{group}",
                                    exception: exception)
            end

            # Sets the immutable attribute on the system libraries.
            # Example: Locking protects usr/lib64 under the configured root.
            def self.setLibSystemAccess(commandLine : CommandLine, locked : Bool)
                mode = (locked ? "+" : "-")
                target = "usr/lib64"

                command = "/usr/bin/chattr -R -f #{mode}i #{commandLine.settings.rootPath}#{target}"

                process = commandLine.runSystemCommand(
                    command: command,
                    asRoot: true,
                    viaChroot: false
                )

                if !process.success? && process.exit_code != 1
                    ISM::Error.show(className: "ISM::Core::Security",
                                    functionName: "setLibSystemAccess",
                                    errorTitle: "Failed to set the system access for /#{target}",
                                    error: "Could not change system access")
                end
            end

            # Sets the immutable attribute on the user commands.
            # Example: Locking protects usr/bin under the configured root.
            def self.setBinSystemAccess(commandLine : CommandLine, locked : Bool)
                mode = (locked ? "+" : "-")
                target = "usr/bin"

                command = "/usr/bin/chattr -R -f #{mode}i #{commandLine.settings.rootPath}#{target}"

                process = commandLine.runSystemCommand(
                    command: command,
                    asRoot: true,
                    viaChroot: false
                )

                if !process.success? && process.exit_code != 1
                    ISM::Error.show(className: "ISM::Core::Security",
                                    functionName: "setBinSystemAccess",
                                    errorTitle: "Failed to set the system access for /#{target}",
                                    error: "Could not change system access")
                end
            end

            # Sets the immutable attribute on the system commands.
            # Example: Locking protects usr/sbin under the configured root.
            def self.setSbinSystemAccess(commandLine : CommandLine, locked : Bool)
                mode = (locked ? "+" : "-")
                target = "usr/sbin"

                command = "/usr/bin/chattr -R -f #{mode}i #{commandLine.settings.rootPath}#{target}"

                process = commandLine.runSystemCommand(
                    command: command,
                    asRoot: true,
                    viaChroot: false
                )

                if !process.success? && process.exit_code != 1
                    ISM::Error.show(className: "ISM::Core::Security",
                                    functionName: "setSbinSystemAccess",
                                    errorTitle: "Failed to set the system access for /#{target}",
                                    error: "Could not change system access")
                end
            end

            # Sets the immutable attribute on the software helper executables.
            # Example: Locking protects usr/libexec under the configured root.
            def self.setLibexecSystemAccess(commandLine : CommandLine, locked : Bool)
                mode = (locked ? "+" : "-")
                target = "usr/libexec"

                command = "/usr/bin/chattr -R -f #{mode}i #{commandLine.settings.rootPath}#{target}"

                process = commandLine.runSystemCommand(
                    command: command,
                    asRoot: true,
                    viaChroot: false
                )

                if !process.success? && process.exit_code != 1
                    ISM::Error.show(className: "ISM::Core::Security",
                                    functionName: "setLibexecSystemAccess",
                                    errorTitle: "Failed to set the system access for /#{target}",
                                    error: "Could not change system access")
                end
            end

            # Applies the requested access state to all protected system directories.
            # Example: Passing locked: false unlocks all four directory trees.
            def self.setSystemAccess(commandLine : CommandLine, locked : Bool)
                setLibSystemAccess(commandLine: commandLine, locked: locked)
                setBinSystemAccess(commandLine: commandLine, locked: locked)
                setSbinSystemAccess(commandLine: commandLine, locked: locked)
                setLibexecSystemAccess(commandLine: commandLine, locked: locked)

                rescue exception
                    ISM::Error.show(className: "ISM::Core::Security",
                                    functionName: "setSystemAccess",
                                    errorTitle: "Execution failure",
                                    error: "Failed to execute the function",
                                    exception: exception)
            end

            # Locks the protected system directories under the configured root.
            # Example: ISM calls this after installing software.
            def self.lockSystemAccess(commandLine : CommandLine)
                setSystemAccess(commandLine: commandLine, locked: true)

                rescue exception
                    ISM::Error.show(className: "ISM::Core::Security",
                                    functionName: "lockSystemAccess",
                                    errorTitle: "Execution failure",
                                    error: "Failed to execute the function",
                                    exception: exception)
            end

            # Unlocks the protected system directories under the configured root.
            # Example: ISM calls this before writing installed software.
            def self.unlockSystemAccess(commandLine : CommandLine)
                setSystemAccess(commandLine: commandLine, locked: false)

                rescue exception
                    ISM::Error.show(className: "ISM::Core::Security",
                                    functionName: "unlockSystemAccess",
                                    errorTitle: "Execution failure",
                                    error: "Failed to execute the function",
                                    exception: exception)
            end

        end

    end

end
