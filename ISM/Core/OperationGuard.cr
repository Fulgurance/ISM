module ISM

    module Core

        module OperationGuard

            module Default

                Directory = "/run/#{CommandLine::Default::Name}"
                LockFilename = "operation.lock"
                UnsafePathText = "The ISM operation lock path is unsafe: %s"
                BusyExitCode = 75

            end

            # Takes the host operation lock immediately or returns nil if another process owns it.
            # Close the descriptor to release it. An inherited descriptor keeps it held in a child.
            def self.acquire(directory : String = Default::Directory) : File?
                prepareDirectory(path: directory)
                path = File.join(directory, Default::LockFilename)
                information = File.info?(path, follow_symlinks: false)

                if information
                    validatePath(path: path, information: information, directory: false)
                end

                lock = File.open(path, "a", perm: 0o600)

                begin
                    lock.flock_exclusive(blocking: false)
                    lock.close_on_exec = false
                    return lock
                rescue exception : IO::Error
                    lock.close
                    if {Errno::EAGAIN, Errno::EWOULDBLOCK}.includes?(exception.os_error)
                        return nil
                    end

                    raise exception
                rescue exception
                    lock.close
                    raise exception
                end
            end

            # Creates a private directory once, including when two processes start together.
            private def self.prepareDirectory(path : String)
                begin
                    Dir.mkdir(path, mode: 0o700)
                rescue exception : File::AlreadyExistsError
                    # Check the directory another invocation created before using it.
                end

                information = File.info(path, follow_symlinks: false)
                validatePath(path: path, information: information, directory: true)
            end

            # Refuses symlinks, other owners, and permissions that expose the lock.
            private def self.validatePath(path : String, information : File::Info, directory : Bool)
                correctType = directory ? information.directory? : information.file?
                privatePermissions = (information.permissions.to_i & 0o077) == 0

                if !correctType || !privatePermissions || information.owner_id != LibC.geteuid.to_s
                    raise IO::Error.new(Default::UnsafePathText % {path})
                end
            end

        end

    end

end
