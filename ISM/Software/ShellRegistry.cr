module ISM
    # The manager validates paths inside the target, including merged /usr links.
    class ShellRegistry
        module Default
            Registry = Software::Information::ShellRegistryPath
            Accounts = "etc/passwd"
            Marker = "# ISM login shell "
        end

        @root : String

        @root : String

        def initialize
            @root = ISM::Error.guard { File.realpath(Ism.settings.rootPath) }
            @guard = Software::SecurityMetadata::MountGuard.new(@root)
        end

        private def trusted(path, directory = false)
            @guard.checkDestination(path)
            info = File.info(path, follow_symlinks: false)

            unless (directory ? info.directory? : info.file?) && info.owner_id == "0" && (info.permissions.value & 0o022).zero?
                raise IO::Error.new("Unsafe shell configuration path #{path}")
            end
            info
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        private def read(relative)
            path = File.join(@root, relative)
            trusted(File.dirname(path), true)
            unless File.info?(path, follow_symlinks: false)
                return ""
            end
            trusted(path)
            File.read(path)
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        private def write(text)
            path = File.join(@root, Default::Registry)
            @guard.checkDestination(path)
            previous = File.info?(path, follow_symlinks: false)
            temporary = File.tempfile("shells", nil, dir: File.dirname(path))

            begin
                temporary.print(text)
                temporary.flush
                if previous
                    trusted(path)
                    File.chown(temporary.path, 0, previous.group_id.to_i)
                end
                File.chmod(temporary.path, previous.try(&.permissions.value) || 0o644)
                temporary.fsync
                temporary.close
                File.rename(temporary.path, path)
            ensure
                temporary.close
                File.delete?(temporary.path)
            end
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        private def resolve(path : String)
            Software::Information.validateProgram(path)
            pending = path.split('/', remove_empty: true)
            parts = Array(String).new
            links = 0

            until pending.empty?
                part = pending.shift

                if part == "."
                    next
                end
                if part == ".."
                    if parts.empty?
                        raise IO::Error.new("Shell escapes target")
                    end
                    parts.pop
                    next
                end
                current = File.join([@root] + parts + [part])
                @guard.checkDestination(current)
                info = File.info?(current, follow_symlinks: false)

                unless info
                    return nil
                end
                if info.symlink?
                    links += 1
                    unless links <= 40 && info.owner_id == "0"
                        raise IO::Error.new("Unsafe shell link #{current}")
                    end
                    target = File.readlink(current)

                    if target.starts_with?('/')
                        parts.clear
                    end
                    pending = target.split('/', remove_empty: true) + pending
                elsif pending.empty?
                    mode = trusted(current).permissions.value

                    unless (mode & 0o6111) == 0o111
                        raise IO::Error.new("Invalid executable #{path}")
                    end
                    return "/#{(parts + [part]).join('/')}"
                else
                    trusted(current, true)
                    parts << part
                end
            end
            raise IO::Error.new("Invalid shell #{path}")
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        private def verify(provider, path)
            logical = resolve(path)
            # An intermediate pass can legitimately provide only some declared programs.
            if !logical && provider.passEnabled
                return nil
            end
            unless logical
                raise IO::Error.new("Missing program #{path}")
            end
            record = provider.installedFiles.find { |entry| entry.path == logical }
            actual = Software::Information::InstalledFile.capture(logical, File.join(@root, logical))

            unless record && record.checksum && record.checksum == actual.try(&.checksum)
                raise IO::Error.new("Cannot confirm ownership of #{path} by #{provider.fullVersionName}")
            end
            logical
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        # Verify the whole batch before changing the shared file.
        def register(providers)
            denied = Set(String).new
            candidates = Hash(String, String).new

            providers.each do |provider|
                provider.loginDenialPrograms.each do |path|
                    if program = verify(provider, path)
                        denied << program
                    end
                end
                provider.shells.each do |path|
                    if program = verify(provider, path)
                        candidates[path] = program
                    end
                end
            end
            if candidates.empty? && denied.empty?
                return
            end

            text = read(Default::Registry)
            existing = text.lines.map(&.strip).select(&.starts_with?('/')).to_set

            if candidates.values.any? { |program| denied.includes?(program) } ||
               (!denied.empty? && existing.any? { |path| denied.includes?(resolve(path)) })
                raise IO::Error.new("A login denial program cannot be registered as a login shell")
            end
            additions = candidates.keys.reject { |path| existing.includes?(path) }

            if additions.empty?
                return
            end
            updated = String.build do |output|
                output << text
                unless text.empty? || text.ends_with?('\n')
                    output << '\n'
                end
                additions.each { |path| output.puts("#{Default::Marker}#{path}", path) }
            end
            write(updated)
            additions.each { |path| Core::Notification.runningProcess("Register login shell #{path}") }
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        def validate(software)
            shells = read(Default::Registry).lines.map(&.strip).select(&.starts_with?('/'))
            providers = Ism.completedInstalledSoftwares

            software.accounts.each do |entry|
                path = entry.shell

                unless path
                    next
                end
                resolved = resolve(path)

                if resolved && shells.includes?(path)
                    next
                end
                if resolved && providers.any? { |item| item.loginDenialPrograms.any? { |program| resolve(program) == resolved && verify(item, program) == resolved } }
                    next
                end
                raise IO::Error.new("Unregistered login shell #{path} for #{entry.name}")
            end
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        def unregister(provider, remaining, preview = false)
            active = read(Default::Accounts).lines.compact_map { |line| line.split(':')[6]? }.select(&.starts_with?('/'))
            text = read(Default::Registry)
            updated = text
            (provider.shells + provider.loginDenialPrograms).each do |path|
                if remaining.any? do |item|
                    !item.passEnabled && (provider.shells.includes?(path) ? item.shells.includes?(path) : item.loginDenialPrograms.includes?(path))
                end
                    next
                end
                resolved = resolve(path)

                if active.any? { |used| used == path || (resolved && resolve(used) == resolved) }
                    raise IO::Error.new("Cannot remove #{path} while it is assigned to a user")
                end
                unless provider.shells.includes?(path)
                    next
                end
                pair = "#{Default::Marker}#{path}\n#{path}\n"
                updated = ("\n" + updated).sub("\n#{pair}", "\n").lchop('\n')
            end
            if !preview && updated != text
                write(updated)
            end
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        def self.validateAccounts(software)
            unless software.accounts.any?(&.shell)
                return
            end
            Core::Security.runAsSuperUser(propagate: true) { new.validate(software) }
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        def self.registerInstalledPasses(completed)
            if File.realpath(Ism.settings.rootPath) == "/"
                raise IO::Error.new("Shell initialization requires an offline target")
            end
            providers = completed.select { |item| item.passEnabled && (!item.shells.empty? || !item.loginDenialPrograms.empty?) }

            if providers.empty?
                return
            end
            Core::Security.runAsSuperUser(propagate: true) { new.register(providers) }
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        def self.publish(software)
            Core::Security.runAsSuperUser(propagate: true) { new.register([software]) }
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        def self.remove(software, remaining, preview = false)
            if software.shells.empty? && software.loginDenialPrograms.empty?
                return
            end
            Core::Security.runAsSuperUser(propagate: true) { new.unregister(software, remaining, preview) }
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end
    end
end
