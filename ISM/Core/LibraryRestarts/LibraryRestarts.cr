module ISM
    module Core
        # Track old shared library files across one installation plan.
        # Example: the old inode can stay mapped after an atomic replacement.
        class LibraryRestarts

            @mappingIds = Hash(Default::Identity, Default::Identity).new
            @original = Hash(Default::Identity, Hash(String, String)).new
            @incomplete = false

            # Save the old file and the name that selected it before publication.
            # Example: libfoo.so.1 can switch from libfoo.so.1.7 to libfoo.so.1.8.
            def remember(path : String)
                resolved = LibraryDependencies.resolveTargetFile(root: "/", path: path)

                if !resolved || !LibraryDependencies.elfArchitecture(path: resolved)
                    return
                end

                identity = fileIdentity(path: resolved)

                if identity
                    @mappingIds[identity] ||= mappingIdentity(path: resolved, fallback: identity)
                    paths = @original[identity] ||= Hash(String, String).new
                    paths[path] = resolved
                end
            rescue IO::Error
                @incomplete = true
            end

            # Compare the device major, minor and inode with the corresponding /proc fields.
            # Example: equal inode numbers on different filesystems identify different files.
            private def fileIdentity(path : String) : Default::Identity?
                if LibC.stat(path, out information) != 0
                    return nil
                end

                number = information.st_dev.to_u64
                major = ((number >> 32) & 0xffff_f000) | ((number >> 8) & 0xfff)
                minor = ((number >> 12) & 0xffff_ff00) | (number & 0xff)
                return {major, minor, information.st_ino.to_u64}
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            # Overlay filesystems can expose a different device to mmap than to stat.
            # Example: read the kernel's mapping ID without reading or executing a mapped byte.
            private def mappingIdentity(path : String, fallback : Default::Identity) : Default::Identity
                flags = LibC::O_RDONLY | LibC::O_NOFOLLOW | LibC::O_NONBLOCK | LibC::O_CLOEXEC
                descriptor = LibC.open(path, flags)

                if descriptor >= 0
                    begin
                        identity = probeIdentity(descriptor: descriptor)

                        if identity
                            return identity
                        end
                    ensure
                        LibC.close(descriptor)
                    end
                end

                @incomplete = true
                return fallback
            rescue IO::Error
                @incomplete = true
                return fallback
            end

            # Match the address of a temporary no-access mapping and release it on every exit.
            # Example: a merged filesystem may use device 00:26 in maps and 00:27 in stat.
            private def probeIdentity(descriptor : Int32) : Default::Identity?
                pointer = LibC.mmap(nil, 1, LibC::PROT_NONE, LibC::MAP_PRIVATE, descriptor, 0)

                if pointer == LibC::MAP_FAILED
                    return nil
                end

                begin
                    prefix = "#{pointer.address.to_s(16)}-"

                    File.each_line(Default::OwnMappings) do |line|
                        if line.starts_with?(prefix)
                            fields = Default::ProbeMapping.match(line)

                            if fields
                                return {fields[1].to_u64(16), fields[2].to_u64(16), fields[3].to_u64}
                            end
                        end
                    end
                ensure
                    LibC.munmap(pointer, 1)
                end

                return nil
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            # Check final destinations once. Ignore a link recreated with the same target.
            # Example: a second installation in this plan may restore the original provider.
            private def changedLibraries
                changed = Hash(Default::Identity, String).new

                @original.each do |identity, paths|
                    paths.each do |path, resolved|
                        if fileIdentity(path: path) != identity
                            changed[@mappingIds[identity]] = resolved
                            break
                        end
                    end
                end

                return changed
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            # Inspect the live system once after publication and obsolete library cleanup.
            # Example: a build under /mnt/ism must never report processes on the host.
            def report(root : String) : Report
                result = Report.new

                if root != "/"
                    return result
                end

                result.incomplete = @incomplete
                changed = changedLibraries

                if !changed.empty?
                    Security.runAsSuperUser do
                        scanProcesses(changed: changed, result: result)
                    end
                end

                return result
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            # Ignore the generated task and its parent CLI because both are about to exit.
            # Example: list the web server while leaving restart decisions to the user.
            private def scanProcesses(changed, result : Report)
                task = Process.pid
                commandLine = Process.ppid

                Dir.each_child(Default::ProcessDirectory) do |entry|
                    if !Default::ProcessNumber.matches?(entry)
                        next
                    end

                    pid = entry.to_i64

                    if pid != task && pid != commandLine
                        inspectProcess(pid: pid, changed: changed, result: result)
                    end
                end
            rescue IO::Error
                result.incomplete = true
            end

            # Verify that the PID still belongs to the same process after reading its maps.
            # Example: a short-lived compiler can disappear between these reads.
            private def inspectProcess(pid : Int64, changed, result : Report)
                directory = File.join(Default::ProcessDirectory, pid.to_s)
                started = startTime(directory: directory)
                libraries = mappedLibraries(directory: directory, changed: changed)

                if libraries.empty?
                    return
                end

                name = File.read(File.join(directory, Default::ProcessName)).chomp.scrub

                if started && started == startTime(directory: directory)
                    result.processes[pid] = {name, libraries.to_a.sort}
                end
            rescue IO::Error
                if directory && Dir.exists?(directory)
                    result.incomplete = true
                end
            end

            # Field 22 follows the process name, which can itself contain spaces or parentheses.
            # Example: parse the fields after the final closing parenthesis in /proc/42/stat.
            private def startTime(directory : String) : String?
                status = File.read(File.join(directory, Default::ProcessStatus))
                return status.rpartition(')').last.split[Default::StartTimeIndex]?
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            # Match executable file mappings without trusting the displayed pathname.
            # Example: several mapped segments of a deleted library produce one result.
            private def mappedLibraries(directory : String, changed) : Set(String)
                libraries = Set(String).new

                File.each_line(File.join(directory, Default::ProcessMappings)) do |line|
                    fields = Default::ExecutableMapping.match(line)

                    if !fields
                        next
                    end

                    identity = {fields[1].to_u64(16), fields[2].to_u64(16), fields[3].to_u64}
                    path = changed[identity]?

                    if path
                        libraries << path
                    end
                end

                return libraries
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

        end
    end
end
