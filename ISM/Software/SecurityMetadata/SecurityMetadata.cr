module ISM

    class Software

        # Applies a resolved security map to a single installation target.
        class SecurityMetadata

            @targetFileContexts : String? = nil
            @checkedTargetPolicy = false
            @mountGuard : MountGuard? = nil

            @root : String

            @root : String

            def initialize(@commandLine : CommandLine::Context, @reportSkippedMounts : Bool = true)
                @root = ISM::Error.guard { File.realpath(@commandLine.hostSettings.targetPath) }

                @users = {"root" => 0}
                @groups = {"root" => 0}
            end

            def mountGuard : MountGuard
                return @mountGuard ||= MountGuard.new(@root, reportSkippedMounts: @reportSkippedMounts)
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            # Resolve the parent and reject links leading outside an offline target.
            def checkedPath(path : String) : String
                parent = File.realpath(File.dirname(path))

                unless @root == "/" || parent == @root || parent.starts_with?("#{@root}/")
                    raise IO::Error.new("Installation path leaves the target root: #{path}")
                end
                return File.join(parent, File.basename(path))
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            # Replays metadata once per filesystem object, including files with hard links.
            def applyInstalledMaps(softwares : Array(Software::Information), currentMap : Software::SecurityMap,
                                   currentPaths : Array(String), deferUnavailableAccounts : Bool)
                if deferUnavailableAccounts
                    validateBootstrapDirectoryRules(map: currentMap)
                end

                entries = installedMapEntries(softwares: softwares)
                addCurrentMapEntries(entries: entries, map: currentMap, paths: currentPaths,
                                     allowWorkspaceRoots: !deferUnavailableAccounts)
                entries.each_value do |entry|
                    path, descriptor, _ = entry

                    begin
                        apply(path: path, descriptor: descriptor)
                    rescue exception : UnavailableTargetAccount
                        if !deferUnavailableAccounts
                            raise exception
                        end
                    end
                end
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            # Uses exact rules before patterns and defaults. Equal ranks retain the first sorted owner.
            private def installedMapEntries(softwares : Array(Software::Information))
                entries = Hash(Tuple(UInt64, UInt64), Tuple(String, ISM::Software::SecurityDescriptor, Int32)).new

                softwares.sort_by { |software| software.fullVersionName }.each do |software|
                    if software.installedFiles.empty?
                        next
                    end

                    if software.authenticatedMap == Integrity::Default::NoMap
                        next
                    end

                    map = software.securityMap

                    software.installedFiles.each do |file|
                        addBootstrapEntry(entries: entries, map: map, target: file.path)
                    end
                end
                return entries
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            # Pass2 previously set these modes directly. Require exact rules before entering the chroot.
            private def validateBootstrapDirectoryRules(map : Software::SecurityMap)
                Default::BootstrapDirectoryModes.each do |target|
                    rule = map.matchingDescriptor(path: target, type: "directory")

                    if !rule || rule[1] != 2
                        raise ArgumentError.new(Default::MissingBootstrapDirectoryRule % target)
                    end

                    path = File.join(@root, target.lchop('/'))

                    unless mountGuard.allowsMetadata?(path: path)
                        next
                    end

                    path = checkedPath(path)

                    unless File.info(path, follow_symlinks: false).directory?
                        raise IO::Error.new(Default::MissingBootstrapDirectoryRule % target)
                    end
                end
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            # Includes the pending installer's recorded paths and its exact targets.
            # Exact targets cover existing directories such as /tmp even without an installed-file record.
            private def addCurrentMapEntries(entries : Hash(Tuple(UInt64, UInt64), Tuple(String, ISM::Software::SecurityDescriptor, Int32)), map : Software::SecurityMap,
                                             paths : Array(String), allowWorkspaceRoots : Bool)
                paths.each do |target|
                    addBootstrapEntry(entries: entries, map: map, target: target)
                end

                map.descriptors.each do |descriptor|
                    target = map.exactTarget(descriptor)

                    if target
                        addBootstrapEntry(entries: entries, map: map, target: target,
                                          exactOnly: true, allowWorkspaceRoots: allowWorkspaceRoots)
                    end
                end
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            # Applies one rule per inode, preferring the running map for the three Pass2 directory modes.
            private def addBootstrapEntry(entries : Hash(Tuple(UInt64, UInt64), Tuple(String, ISM::Software::SecurityDescriptor, Int32)), map : Software::SecurityMap, target : String,
                                          exactOnly = false, allowWorkspaceRoots = false)
                path = installedMapPath(recordedPath: target)

                if !path || excludedBootstrapPath?(path: target, allowWorkspaceRoots: allowWorkspaceRoots)
                    return
                end

                unless mountGuard.allowsMetadata?(path: path)
                    return
                end

                information = File.info?(path, follow_symlinks: false)

                unless information && (information.file? || information.directory?)
                    return
                end

                physicalPath = checkedPath(path)
                relativePath = physicalPath.lchop(@root.rstrip('/'))

                if excludedBootstrapPath?(path: relativePath, allowWorkspaceRoots: allowWorkspaceRoots) ||
                   !mountGuard.allowsMetadata?(path: physicalPath)
                    return
                end

                type = information.directory? ? "directory" : "file"

                candidate = map.matchingDescriptor(path: target, type: type)
                rank = candidate ? candidate[1] : 0

                if exactOnly && rank != 2
                    return
                end

                if exactOnly && information.directory? && Default::BootstrapDirectoryModes.includes?(target)
                    rank = 3
                end

                identity = installedMapIdentity(path: physicalPath)
                previous = entries[identity]?

                if !previous || rank > previous[2]
                    descriptor = candidate ? candidate[0] : map.descriptor(path: target, realPath: physicalPath)

                    entries[identity] = {physicalPath, descriptor, rank}
                end
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            # Identifies a file by device and inode. Hard links such as /usr/bin/as
            # and /usr/x86_64-unknown-linux-gnu/bin/as return the same pair.
            private def installedMapIdentity(path : String) : Tuple(UInt64, UInt64)
                if LibC.lstat(path, out information) != 0
                    raise File::Error.from_errno("Failed to identify installed path", file: path)
                end

                return {information.st_dev.to_u64, information.st_ino.to_u64}
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            private def installedMapPath(recordedPath : String) : String?
                if !recordedPath.starts_with?('/') || recordedPath.split('/').any? { |part| part.in?(".", "..") }
                    raise ArgumentError.new("Invalid recorded installation path #{recordedPath.inspect}")
                end

                path = recordedPath.squeeze('/').rstrip('/')

                if path.empty?
                    return nil
                end

                return File.join(@root, path.lchop('/'))
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            # Leaves ISM's internal state, staging and log directories writable by its service account.
            private def excludedBootstrapPath?(path : String, allowWorkspaceRoots : Bool) : Bool
                normalized = path.squeeze('/').rstrip('/')

                return {Path::TemporaryDirectory, Path::RuntimeDataDirectory, Path::LogsDirectory}.any? do |directory|
                    prefix = "/#{directory.rstrip('/')}"
                    normalized.starts_with?("#{prefix}/") || (normalized == prefix && !allowWorkspaceRoots)
                end
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            def apply(path : String, descriptor : Software::SecurityDescriptor, label = true)
                unless mountGuard.allowsMetadata?(path: path)
                    return
                end

                path = checkedPath(path)

                unless mountGuard.allowsMetadata?(path: path)
                    return
                end

                info = File.info(path, follow_symlinks: false)

                unless info.file? || info.directory?
                    raise IO::Error.new("Security metadata requires a file or directory: #{path}")
                end

                mode = descriptor.mode.to_i(8)
                user = accountId(descriptor.user, "passwd", @users)
                group = accountId(descriptor.group, "group", @groups)

                descriptor.acl.permissions.each { |entry| resolveAclEntry(entry) }
                descriptor.acl.defaultChildPermissions.each { |entry| resolveAclEntry(entry) }
                if user.to_s != info.owner_id || group.to_s != info.group_id
                    File.chown(path, user, group)
                end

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

                if label
                    applyLabel(path, descriptor.selinux.label)
                end

                if info.file?
                    if capabilities = descriptor.capabilities.presence
                        run("setcap #{quote(capabilities)} #{quote(path)}")
                    else
                        removeAttribute(path, "security.capability")
                    end
                elsif descriptor.capabilities.presence
                    raise ArgumentError.new("File capabilities require a regular file: #{path}")
                end
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            private def accountId(name : String, database : String, cache : Hash(String, Int32)) : Int32
                if /\A[0-9]+\z/.matches?(name)
                    return name.to_i32
                end
                if cache.has_key?(name)
                    return cache[name]
                end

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

                    if fields.size > 2 && fields[0] == name
                        return cache[name] = fields[2].to_i32
                    end
                end
                raise UnavailableTargetAccount.new("Unknown target #{database} account #{name.inspect}")
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            private def applyAcl(path : String, attribute : String, entries : Array(String), directoryDefault = false)
                if entries.empty?
                    removeAttribute(path, attribute)
                else
                    resolved = entries.map { |entry| resolveAclEntry(entry) }.join(",")

                    native = Core::Security.runAsSuperUser(propagate: true) do
                        Core::Linux::AccessControlList.apply(path: path, entries: resolved, directoryDefault: directoryDefault)
                    end

                    recordMethod(name: native ? "libacl" : "setfacl")

                    unless native
                        option = directoryDefault ? "-d " : ""

                        run("setfacl -n #{option}--set #{quote(resolved)} -- #{quote(path)}")
                    end
                end
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            private def resolveAclEntry(entry : String) : String
                type, name, permissions = entry.split(':', 3)

                unless type && name && permissions && /\A[r-][w-][x-]\z/.matches?(permissions)
                    raise ArgumentError.new("Invalid ACL entry #{entry.inspect}")
                end
                case type
                when "u", "user"
                    unless name.empty?
                        name = accountId(name, "passwd", @users).to_s
                    end
                when "g", "group"
                    unless name.empty?
                        name = accountId(name, "group", @groups).to_s
                    end
                when "m", "mask", "o", "other"
                    unless name.empty?
                        raise ArgumentError.new("Invalid ACL qualifier #{entry.inspect}")
                    end
                else
                    raise ArgumentError.new("Unknown ACL type #{type.inspect}")
                end
                return "#{type}:#{name}:#{permissions}"
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            private def removeAttribute(path : String, attribute : String)
                if LibC.lremovexattr(path, attribute) != 0
                    errno = Errno.value

                    unless errno.in?(Errno::ENODATA, Errno::EOPNOTSUPP)
                        raise File::Error.from_os_error("Unable to remove #{attribute}", errno, file: path)
                    end
                end
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            @reportedMethods = Set(String).new

            private def recordMethod(name : String)
                if @reportedMethods.add?(name)
                    ISM::Log.event(kind: "metadata", status: name)
                end
            rescue failure
                ISM::Error.propagate(failure)
            end

            private def setContext(path : String, label : String)
                native = Core::Security.runAsSuperUser(propagate: true) do
                    Core::Linux::SecurityContext.apply(path: path, label: label)
                end

                recordMethod(name: native ? "libselinux" : "chcon")

                unless native
                    run(Process.quote(["chcon", "--", label, path]))
                end
            rescue failure
                ISM::Error.propagate(failure)
            end

            def applyLabel(path : String, label : String?)
                unless label = label.presence
                    return
                end
                if label != "policy"
                    setContext(path: path, label: label)
                elsif @root == "/"
                    if File.exists?("/sys/fs/selinux/enforce")
                        run("restorecon -F -- #{quote(path)}")
                    end
                elsif contexts = targetFileContexts
                    targetPath = path.lchop(@root)
                    # Use the target policy for the target-relative filename. Query the
                    # installed object type explicitly because the host path is different.
                    kind = File.directory?(path) ? "dir" : "file"
                    buffer = IO::Memory.new
                    query = ["-n", "-N", "-f", contexts, "-m", kind, "--", targetPath]

                    unless metadataTool(name: "matchpathcon", args: query, output: buffer).success? && !buffer.empty?
                        raise IO::Error.new("Cannot resolve security context")
                    end

                    setContext(path: path, label: buffer.to_s.strip)
                end
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            private def targetFileContexts : String?
                if @checkedTargetPolicy
                    return @targetFileContexts
                end

                @checkedTargetPolicy = true
                config = File.join(@root, "etc/selinux/config")

                unless File.file?(config)
                    return nil
                end

                config = File.realpath(config)
                checkedPath(config)
                settings = Hash(String, String).new

                File.each_line(config) do |line|
                    key, separator, value = line.strip.partition('=')

                    if !separator.empty?
                        settings[key] = value.strip
                    end
                end
                if settings["SELINUX"]? == "disabled"
                    return nil
                end

                policy = settings["SELINUXTYPE"]? || "targeted"

                unless /\A[\w-]+\z/.matches?(policy)
                    raise ArgumentError.new("Invalid target SELinux policy")
                end

                path = File.join(@root, "etc/selinux", policy, "contexts/files/file_contexts")
                @targetFileContexts = checkedPath(File.realpath(path))
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            private def quote(value : String) : String
                return "'#{value.gsub("'", "'\\''")}'"
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            private def metadataTool(name : String, args : Array(String), output = Process::Redirect::Inherit)
                unless %w(setcap setfacl chcon restorecon matchpathcon).includes?(name)
                    raise ArgumentError.new(name)
                end

                program = %w(/usr/sbin /usr/bin).map { |dir| File.join(dir, name) }.find! { |file| File::Info.executable?(file) }

                Core::Security.runAsSuperUser do
                    ISM::Log.run(command: program, args: args, output: output, clear_env: true, env: Core::TaskWorkspace::Default::Environment)
                end
            rescue failure
                ISM::Error.propagate(failure)
            end

            private def run(command : String)
                parts = Process.parse_arguments(command)
                program = parts.shift
                process = metadataTool(name: program, args: parts)

                unless process.success?
                    raise IO::Error.new("Failed to apply security metadata: #{command}")
                end
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

        end
    end
end
