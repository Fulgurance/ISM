lib LibC
    fun lremovexattr(path : Char*, name : Char*) : Int
end

module ISM

    class Software

        # Applies a resolved security map to a single installation target.
        class SecurityMetadata

            @targetFileContexts : String? = nil
            @checkedTargetPolicy = false

            class UnavailableTargetAccount < ArgumentError
            end

            def initialize(@commandLine : CommandLine)
                @root = File.realpath(@commandLine.settings.rootPath)
                @users = {"root" => 0}
                @groups = {"root" => 0}
            end

            # Resolve the parent and reject links leading outside an offline target.
            def checkedPath(path : String) : String
                parent = File.realpath(File.dirname(path))
                unless @root == "/" || parent == @root || parent.starts_with?(@root + "/")
                    raise IO::Error.new("Installation path leaves the target root: #{path}")
                end
                return File.join(parent, File.basename(path))
            end

            # Replays metadata once per filesystem object, including files with hard links.
            def applyInstalledMaps(softwares : Array(Software::Information), deferUnavailableAccounts : Bool)
                entries = installedMapEntries(softwares: softwares)
                entries.each_value do |entry|
                    path, descriptor, _ = entry
                    begin
                        apply(path: path, descriptor: descriptor)
                    rescue exception : UnavailableTargetAccount
                        raise exception unless deferUnavailableAccounts

                        Core::Notification.deferredBootstrapSecurityMap(path: path, reason: exception.message.to_s)
                    end
                end
            end

            # Uses exact rules before patterns and defaults. Equal ranks retain the first sorted owner.
            private def installedMapEntries(softwares : Array(Software::Information))
                entries = Hash(Tuple(UInt64, UInt64), Tuple(String, Software::SecurityDescriptor, Int32)).new
                softwares.sort_by { |software| software.fullVersionName }.each do |software|
                    if software.installedFiles.empty?
                        next
                    end

                    mapPath = software.securityMapFilePath
                    if !File.file?(mapPath)
                        Core::Notification.missingBootstrapSecurityMap(software: software)
                        next
                    end

                    map = software.securityMap
                    software.installedFiles.each do |file|
                        path = installedMapPath(recordedPath: file.path)
                        next unless path

                        information = File.info?(path, follow_symlinks: false)
                        next unless information && (information.file? || information.directory?)

                        physicalPath = checkedPath(path)
                        next if bootstrapWorkspacePath?(path: physicalPath.lchop(@root.rstrip('/')))

                        type = information.directory? ? "directory" : "file"
                        candidate = map.matchingDescriptor(path: file.path, type: type)
                        rank = candidate ? candidate[1] : 0
                        identity = installedMapIdentity(path: physicalPath)
                        previous = entries[identity]?
                        if !previous || rank > previous[2]
                            descriptor = candidate ? candidate[0] : map.descriptor(path: file.path, realPath: physicalPath)
                            entries[identity] = {physicalPath, descriptor, rank}
                        end
                    end
                end
                return entries
            end

            # Identifies a file by device and inode. Hard links such as /usr/bin/as
            # and /usr/x86_64-unknown-linux-gnu/bin/as return the same pair.
            private def installedMapIdentity(path : String) : Tuple(UInt64, UInt64)
                if LibC.lstat(path, out information) != 0
                    raise File::Error.from_errno("Failed to identify installed path", file: path)
                end

                return {information.st_dev.to_u64, information.st_ino.to_u64}
            end

            private def installedMapPath(recordedPath : String) : String?
                if !recordedPath.starts_with?('/') || recordedPath.split('/').any? { |part| part.in?(".", "..") }
                    raise ArgumentError.new("Invalid recorded installation path #{recordedPath.inspect}")
                end

                path = recordedPath.squeeze('/').rstrip('/')
                if path.empty? || bootstrapWorkspacePath?(path: path)
                    return nil
                end

                return File.join(@root, path.lchop('/'))
            end

            # Leaves ISM's internal state, staging and log directories writable by its service account.
            private def bootstrapWorkspacePath?(path : String) : Bool
                {Path::TemporaryDirectory, Path::RuntimeDataDirectory, Path::LogsDirectory}.any? do |directory|
                    prefix = "/" + directory.rstrip('/')
                    path == prefix || path.starts_with?(prefix + "/")
                end
            end

            def apply(path : String, descriptor : Software::SecurityDescriptor, label = true)
                path = checkedPath(path)
                info = File.info(path, follow_symlinks: false)
                unless info.file? || info.directory?
                    raise IO::Error.new("Security metadata requires a file or directory: #{path}")
                end

                mode = descriptor.mode.to_i(8)
                user = accountId(descriptor.user, "passwd", @users)
                group = accountId(descriptor.group, "group", @groups)
                descriptor.acl.permissions.each { |entry| resolveAclEntry(entry) }
                descriptor.acl.defaultChildPermissions.each { |entry| resolveAclEntry(entry) }
                File.chown(path, user, group) if user.to_s != info.owner_id || group.to_s != info.group_id

                applyAcl(path, "system.posix_acl_access", descriptor.acl.permissions)
                if info.directory?
                    applyAcl(path, "system.posix_acl_default", descriptor.acl.defaultChildPermissions, directoryDefault: true)
                elsif !descriptor.acl.defaultChildPermissions.empty?
                    raise ArgumentError.new("Default child permissions require a directory: #{path}")
                end

                # The mode and the access ACL share the owner, mask/group and other bits.
                if !descriptor.acl.permissions.empty?
                    aclMode = File.info(path, follow_symlinks: false).permissions.value
                    if (aclMode & 0o777) != (mode & 0o777)
                        raise ArgumentError.new("Mode and access ACL disagree for #{path}")
                    end
                end
                File.chmod(path, mode)

                applyLabel(path, descriptor.selinux.label) if label

                if info.file?
                    if capabilities = descriptor.capabilities.presence
                        run("setcap #{quote(capabilities)} #{quote(path)}")
                    else
                        removeAttribute(path, "security.capability")
                    end
                elsif descriptor.capabilities.presence
                    raise ArgumentError.new("File capabilities require a regular file: #{path}")
                end
            end

            private def accountId(name : String, database : String, cache : Hash(String, Int32)) : Int32
                return name.to_i32 if /\A[0-9]+\z/.matches?(name)
                return cache[name] if cache.has_key?(name)

                if @root == "/"
                    id = database == "passwd" ? System::User.find_by(name: name).id : System::Group.find_by(name: name).id
                    return cache[name] = id.to_i32
                end

                accountFile = checkedPath(File.join(@root, "etc", database))
                if File.symlink?(accountFile)
                    accountFile = File.realpath(accountFile)
                    checkedPath(accountFile)
                end
                if !File.file?(accountFile)
                    raise UnavailableTargetAccount.new("Target account file is missing: #{accountFile}")
                end

                File.each_line(accountFile) do |line|
                    fields = line.split(':', 4)
                    return cache[name] = fields[2].to_i32 if fields.size > 2 && fields[0] == name
                end
                raise UnavailableTargetAccount.new("Unknown target #{database} account #{name.inspect}")
            end

            private def applyAcl(path : String, attribute : String, entries : Array(String), directoryDefault = false)
                if entries.empty?
                    removeAttribute(path, attribute)
                else
                    resolved = entries.map { |entry| resolveAclEntry(entry) }.join(",")
                    # Replace only the requested ACL and keep its declared mask.
                    option = directoryDefault ? "-d " : ""
                    run("setfacl -n #{option}--set #{quote(resolved)} -- #{quote(path)}")
                end
            end

            private def resolveAclEntry(entry : String) : String
                type, name, permissions = entry.split(':', 3)
                unless type && name && permissions && /\A[r-][w-][x-]\z/.matches?(permissions)
                    raise ArgumentError.new("Invalid ACL entry #{entry.inspect}")
                end
                case type
                when "u", "user"
                    name = accountId(name, "passwd", @users).to_s unless name.empty?
                when "g", "group"
                    name = accountId(name, "group", @groups).to_s unless name.empty?
                when "m", "mask", "o", "other"
                    raise ArgumentError.new("Invalid ACL qualifier #{entry.inspect}") unless name.empty?
                else
                    raise ArgumentError.new("Unknown ACL type #{type.inspect}")
                end
                return "#{type}:#{name}:#{permissions}"
            end

            private def removeAttribute(path : String, attribute : String)
                if LibC.lremovexattr(path, attribute) != 0
                    errno = Errno.value
                    unless errno.in?(Errno::ENODATA, Errno::EOPNOTSUPP)
                        raise File::Error.from_os_error("Unable to remove #{attribute}", errno, file: path)
                    end
                end
            end

            def applyLabel(path : String, label : String?)
                return unless label = label.presence
                if label != "policy"
                    run("chcon -- #{quote(label)} #{quote(path)}")
                elsif @root == "/"
                    run("restorecon -F -- #{quote(path)}") if File.exists?("/sys/fs/selinux/enforce")
                elsif contexts = targetFileContexts
                    targetPath = path.lchop(@root)
                    # Use the target policy for the target-relative filename. Query the
                    # installed object type explicitly because the host path is different.
                    kind = File.directory?(path) ? "dir" : "file"
                    run("label=$(matchpathcon -n -N -f #{quote(contexts)} -m #{kind} -- #{quote(targetPath)}) && chcon -- \"$label\" #{quote(path)}")
                end
            end

            private def targetFileContexts : String?
                return @targetFileContexts if @checkedTargetPolicy
                @checkedTargetPolicy = true
                config = File.join(@root, "etc/selinux/config")
                return nil unless File.file?(config)
                config = File.realpath(config)
                checkedPath(config)
                settings = Hash(String, String).new
                File.each_line(config) do |line|
                    key, separator, value = line.strip.partition('=')
                    settings[key] = value.strip if !separator.empty?
                end
                return nil if settings["SELINUX"]? == "disabled"
                policy = settings["SELINUXTYPE"]? || "targeted"
                raise ArgumentError.new("Invalid target SELinux policy") unless /\A[\w-]+\z/.matches?(policy)
                path = File.join(@root, "etc/selinux", policy, "contexts/files/file_contexts")
                @targetFileContexts = checkedPath(File.realpath(path))
            end

            private def quote(value : String) : String
                return "'" + value.gsub("'", "'\\''") + "'"
            end

            private def run(command : String)
                process = @commandLine.runSystemCommand(command: command, asRoot: true, viaChroot: false)
                raise IO::Error.new("Failed to apply security metadata: #{command}") unless process.success?
            end

        end

    end

end
