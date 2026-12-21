module ISM

    module Core

        module OperationGuard

            module Default

                Directory = "/run/#{CommandLine::Default::Name}"
                LockFilename = "operation.lock"
                UnsafePathText = "The ISM operation lock path is unsafe: %s"

                enum Resource : UInt8
                    Settings
                    Catalogue
                    Installed
                    Kernel
                    Keyring
                    Version
                end

            end

            # Takes the host operation lock immediately or returns nil if another process owns it.
            # Close the descriptor to release it. An inherited descriptor keeps it held in a child.
            def self.acquire(directory : String = Default::Directory) : File?
                return acquireLock(directory: directory, filename: Default::LockFilename,
                                   shared: false, blocking: false, inherit: true)
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            # Readers share a resource lock. Writers may pass it to a generated task.
            def self.acquireResource(resource : Default::Resource, shared : Bool, blocking : Bool = false,
                                     inherit : Bool = false, directory : String = Default::Directory) : File?
                filename = "#{resource.to_s.downcase}.lock"
                return acquireLock(directory: directory, filename: filename, shared: shared,
                                   blocking: blocking, inherit: inherit)
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            private def self.acquireLock(directory : String, filename : String, shared : Bool,
                                         blocking : Bool, inherit : Bool) : File?
                prepareDirectory(path: directory)
                path = File.join(directory, filename)
                information = File.info?(path, follow_symlinks: false)

                if information
                    validatePath(path: path, information: information, directory: false)
                end

                lock = File.open(path, "a", perm: 0o600)

                begin
                    if shared
                        lock.flock_shared(blocking: blocking)
                    else
                        lock.flock_exclusive(blocking: blocking)
                    end

                    lock.close_on_exec = !inherit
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
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            # Publishes a INF configuration in one rename so readers see a complete file.
            def self.publishConfiguration(path : String, configuration)
                temporary = File.tempfile(nil, nil, dir: File.dirname(path))

                begin
                    configuration.writeData(temporary)
                    temporary.close
                    information = File.info?(path)

                    if information
                        File.chmod(temporary.path, information.permissions)
                    else
                        File.chmod(temporary.path, 0o644)
                    end
                    File.rename(temporary.path, path)
                ensure
                    temporary.close
                    File.delete?(temporary.path)
                end
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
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
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            # Refuses symlinks, other owners, and permissions that expose the lock.
            private def self.validatePath(path : String, information : File::Info, directory : Bool)
                correctType = directory ? information.directory? : information.file?
                privatePermissions = (information.permissions.to_i & 0o077) == 0

                if !correctType || !privatePermissions || information.owner_id != LibC.geteuid.to_s
                    raise IO::Error.new(Default::UnsafePathText % {path})
                end
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

        end

    end

end
