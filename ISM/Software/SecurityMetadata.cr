module ISM

    class Software

        # Applies a resolved security map to a single installation target.
        class SecurityMetadata

            module Default
                MissingBootstrapDirectoryRule = "Missing exact security map rule for bootstrap directory %s"
                BootstrapDirectoryModes = {"/root", "/tmp", "/var/tmp"}
            end

            # Compares the target's expected mounts with the live namespace.
            class MountGuard
                module Default
                    Fstab = "etc/fstab"
                    MountInfo = "/proc/self/mountinfo"
                    AllowOwnershipSweep = "x-ism.manage"
                    ProtectMount = "x-ism.ignore"
                    EscapedCharacter = /\x5c([0-7]{3})/
                    InvalidMountTable = "Invalid Linux mount table"
                    SkippedSweepMount = "Skipping baseline ownership on mount %s"
                    UnexpectedMount = "Skipping permissions on mount %s"
                    ProtectedDestination = "Installation destination is on an unexpected or protected mount: %s"
                end

                struct MountedFilesystem
                    getter id : String
                    getter point : String, root : String, source : String, type : String, device : String
                    getter readOnly : Bool

                    def initialize(@id, @point, @root, @source, @type, @device, @readOnly)
                    end

                    # A recycled mount number alone cannot establish ownership.
                    def identity : String
                        unique = ChrootMounts.uniqueId(path: point)

                        if unique
                            return "#{id}:#{device}:#{type}:#{unique}"
                        end

                        if type == "tmpfs" && point.ends_with?("/run")
                            return "#{id}:#{device}:#{type}:#{ChrootMounts.runtimeToken(path: point)}"
                        end

                        return "#{id}:#{device}:#{type}:#{Digest::SHA256.hexdigest(source)}"
                    rescue ismFailure
                        ISM::Error.propagate(ismFailure)
                    end
                end

                private struct ConfiguredFilesystem
                    getter source : String, type : String, options : Array(String)

                    def initialize(@source, @type, @options)
                    end
                end

                getter mounts : Array(MountedFilesystem)
                @protected = Array(String).new
                @sweepExcluded = Array(String).new
                @reported = Set(String).new
                @checkedParents = Set(String).new

                def initialize(root : String, reportSkippedMounts : Bool = true)
                    initialize(root: root, mountInfo: File.read(Default::MountInfo),
                               fstab: self.class.readFstab(root: root), reportSkippedMounts: reportSkippedMounts)
                end

                def initialize(@root : String, mountInfo : String, fstab : String, @reportSkippedMounts : Bool = true)
                    expected = ISM::Error.guard { configuredMounts(fstab: fstab) }
                    @mounts = ISM::Error.guard { liveMounts(mountInfo: mountInfo) }

                    ISM::Error.guard do
                        mounted = @mounts
                        runtime = File.join(@root, "run")
                        runtimeAllowed = false

                        if @root != "/" && mounted.any? { |entry| entry.point == runtime }
                            identity = ChrootMounts.readRecords(root: @root)["run"]?
                            runtimeAllowed = verifiedRuntime?(point: runtime, identity: identity)
                        end
                        counts = mounted.map { |mount| mount.point }.tally

                        mounted.each do |mount|
                            if mount.point == @root
                                rule = expected["/"]?

                                if mount.readOnly || counts[mount.point] > 1 || (rule && !matches?(mount: mount, rule: rule))
                                    @protected << mount.point
                                end
                            elsif inside?(path: mount.point, parent: @root)
                                target = "/#{mount.point.lchop(@root).lchop('/')}"
                                rule = expected[target]?

                                if @root != "/" && target == "/run"
                                    if runtimeAllowed && runtimePolicyAllows?(rule: rule, fstab: fstab)
                                        @sweepExcluded << mount.point
                                    else
                                        @protected << mount.point
                                    end
                                elsif @root != "/" && target.starts_with?("/run/")
                                    @protected << mount.point
                                elsif !rule || mount.readOnly || counts[mount.point] > 1 || !matches?(mount: mount, rule: rule)
                                    @protected << mount.point
                                elsif !rule.options.includes?(Default::AllowOwnershipSweep)
                                    @sweepExcluded << mount.point
                                end
                            end
                        end
                        expected.each_key do |target|
                            point = target == "/" ? @root : File.join(@root, target.lchop('/'))

                            unless counts.has_key?(point)
                                @protected << point
                            end
                        end
                    end
                end

                # Only the original, independent writable tmpfs may receive staged runtime files.
                # Example: a bind of the host /run shares its device and must fail this check.
                def verifiedRuntime?(point : String, identity : String?) : Bool
                    entries = @mounts.select { |entry| entry.point == point }

                    if entries.size != 1
                        return false
                    end

                    entry = entries.first

                    if !identity
                        return false
                    end

                    return entry.type == "tmpfs" && entry.root == "/" && entry.source == "tmpfs" &&
                           entry.identity == identity && !identity.ends_with?(':') &&
                           !entry.readOnly && @mounts.count { |other| other.device == entry.device } == 1
                rescue ismFailure
                    ISM::Error.propagate(ismFailure)
                end

                # A missing fstab entry is normal during bootstrap. Explicit restrictions still win.
                private def runtimePolicyAllows?(rule : ConfiguredFilesystem?, fstab : String) : Bool
                    if !rule
                        return !fstab.each_line.any? do |line|
                            fields = line.split
                            !line.lstrip.starts_with?('#') && fields.size >= 2 && decodePath(fields[1]) == "/run"
                        end
                    end

                    return {"tmpfs", "auto"}.includes?(rule.type) && {"tmpfs", "none"}.includes?(rule.source) &&
                           rule.options.none? { |option| {Default::ProtectMount, "ro", "bind", "rbind"}.includes?(option) }
                rescue ismFailure
                    ISM::Error.propagate(ismFailure)
                end

                # An unapproved parent also protects any mounts nested within it.
                def allowsMetadata?(path : String) : Bool
                    blocked = @protected.find { |point| inside?(path: path, parent: point) }

                    if @reportSkippedMounts && blocked && @reported.add?(blocked)
                        Core::Notification.runningSubProcess(Default::UnexpectedMount % blocked)
                    end
                    return blocked.nil?
                rescue ismFailure
                    ISM::Error.propagate(ismFailure)
                end

                def checkDestination(path : String)
                    unless allowsMetadata?(path: path)
                        raise IO::Error.new(Default::ProtectedDestination % path)
                    end

                    # Existing symlinked parent directories must also resolve onto an allowed mount.
                    requestedParent = File.dirname(path)

                    if @checkedParents.includes?(requestedParent)
                        return
                    end

                    parent = requestedParent

                    until Dir.exists?(parent) || parent == "/"
                        parent = File.dirname(parent)
                    end
                    if inside?(path: parent, parent: @root)
                        resolved = File.realpath(parent)

                        unless inside?(path: resolved, parent: @root) && allowsMetadata?(path: resolved)
                            raise IO::Error.new(Default::ProtectedDestination % path)
                        end
                    end
                    @checkedParents.add(requestedParent)
                rescue ismFailure
                    ISM::Error.propagate(ismFailure)
                end

                def reportSweepExclusions
                    sweepExclusions.each do |path|
                        Core::Notification.runningSubProcess(Default::SkippedSweepMount % path)
                    end
                rescue ismFailure
                    ISM::Error.propagate(ismFailure)
                end

                def sweepExclusions : Array(String)
                    return (@protected + @sweepExcluded).uniq
                rescue ismFailure
                    ISM::Error.propagate(ismFailure)
                end

                def self.readFstab(root : String) : String
                    return File.read(File.join(root, Default::Fstab))
                rescue File::NotFoundError
                    return ""
                end

                private def resolvedDevice(path : String) : String?
                    if path.starts_with?("/dev/")
                        return File.realpath(path)
                    end
                    return nil
                rescue File::Error
                    return nil
                end

                # Linux mountinfo reports the kernel device number even if /dev/root is only a placeholder.
                private def blockDeviceNumber(path : String) : String?
                    if LibC.stat(path, out information) != 0 || (information.st_mode & LibC::S_IFMT) != LibC::S_IFBLK
                        return nil
                    end

                    number = information.st_rdev.to_u64
                    major = ((number >> 32) & 0xffff_f000) | ((number >> 8) & 0xfff)
                    minor = ((number >> 12) & 0xffff_ff00) | (number & 0xff)
                    return "#{major}:#{minor}"
                rescue ismFailure
                    ISM::Error.propagate(ismFailure)
                end

                private def configuredMounts(fstab : String) : Hash(String, ConfiguredFilesystem)
                    result = Hash(String, ConfiguredFilesystem).new
                    ambiguous = Set(String).new

                    fstab.each_line do |line|
                        fields = line.split

                        if fields.size < 4 || fields[0].starts_with?('#') || fields[2] == "swap"
                            next
                        end

                        point = decodePath(fields[1])

                        if !point.starts_with?('/') || point != File.expand_path(point)
                            next
                        end

                        if result.has_key?(point) || ambiguous.includes?(point)
                            result.delete(point)
                            ambiguous.add(point)
                        else
                            result[point] = ConfiguredFilesystem.new(decodePath(fields[0]), fields[2], fields[3].split(','))
                        end
                    end
                    return result
                rescue ismFailure
                    ISM::Error.propagate(ismFailure)
                end

                private def liveMounts(mountInfo : String) : Array(MountedFilesystem)
                    return mountInfo.lines.map do |line|
                        mount, separator, filesystem = line.partition(" - ")
                        fields = mount.split
                        details = filesystem.split

                        if separator.empty? || fields.size < 6 || details.size < 3
                            raise IO::Error.new(Default::InvalidMountTable)
                        end

                        MountedFilesystem.new(fields[0], decodePath(fields[4]), decodePath(fields[3]), decodePath(details[1]),
                                              details[0], fields[2], fields[5].split(',').includes?("ro") ||
                                              details[2].split(',').includes?("ro"))
                    end
                rescue ismFailure
                    ISM::Error.propagate(ismFailure)
                end

                private def matches?(mount : MountedFilesystem, rule : ConfiguredFilesystem) : Bool
                    if rule.options.includes?(Default::ProtectMount) || rule.options.includes?("bind") ||
                       rule.options.includes?("rbind") || rule.options.includes?("ro")
                        return false
                    end
                    unless rule.type == "auto" || rule.type == mount.type
                        return false
                    end

                    subvolume = rule.options.find { |option| option.starts_with?("subvol=") }

                    if subvolume
                        path = decodePath(subvolume.lchop("subvol="))

                        unless mount.root == "/#{path.lchop('/')}"
                            return false
                        end
                    elsif mount.root != "/" || rule.options.any? { |option| option.starts_with?("subvolid=") && option != "subvolid=5" }
                        # An undeclared bind root or Btrfs subvolume cannot be verified.
                        return false
                    end

                    source = devicePath(source: rule.source)

                    if source.starts_with?("/dev/")
                        expectedDevice = resolvedDevice(path: source)
                        actualDevice = resolvedDevice(path: mount.source)

                        if expectedDevice && expectedDevice == actualDevice
                            return true
                        end

                        return blockDeviceNumber(path: source) == mount.device
                    end

                    return source == mount.source && (mount.type == "nfs" || mount.type == "nfs4" || mount.type == "cifs")
                rescue ismFailure
                    ISM::Error.propagate(ismFailure)
                end

                private def devicePath(source : String) : String
                    key, separator, value = source.partition('=')

                    if !separator.empty? && key.in?("UUID", "PARTUUID", "LABEL", "PARTLABEL")
                        return "/dev/disk/by-#{key.downcase}/#{value}"
                    end
                    return source
                rescue ismFailure
                    ISM::Error.propagate(ismFailure)
                end

                private def inside?(path : String, parent : String) : Bool
                    return path == parent || path.starts_with?("#{parent.rstrip('/')}/")
                rescue ismFailure
                    ISM::Error.propagate(ismFailure)
                end

                private def decodePath(path : String) : String
                    return path.gsub(Default::EscapedCharacter) { |escaped| escaped.byte_slice(1).to_i(8).chr.to_s }
                rescue ismFailure
                    ISM::Error.propagate(ismFailure)
                end
            end

            @targetFileContexts : String? = nil
            @checkedTargetPolicy = false
            @mountGuard : MountGuard? = nil

            class UnavailableTargetAccount < ArgumentError
            end

            @root : String

            @root : String

            def initialize(@commandLine : CommandLine, @reportSkippedMounts : Bool = true)
                @root = ISM::Error.guard { File.realpath(@commandLine.settings.rootPath) }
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

                    mapPath = software.securityMapFilePath

                    if !File.file?(mapPath)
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
                    # Replace only the requested ACL and keep its declared mask.
                    option = directoryDefault ? "-d " : ""
                    run("setfacl -n #{option}--set #{quote(resolved)} -- #{quote(path)}")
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

            def applyLabel(path : String, label : String?)
                unless label = label.presence
                    return
                end
                if label != "policy"
                    run("chcon -- #{quote(label)} #{quote(path)}")
                elsif @root == "/"
                    if File.exists?("/sys/fs/selinux/enforce")
                        run("restorecon -F -- #{quote(path)}")
                    end
                elsif contexts = targetFileContexts
                    targetPath = path.lchop(@root)
                    # Use the target policy for the target-relative filename. Query the
                    # installed object type explicitly because the host path is different.
                    kind = File.directory?(path) ? "dir" : "file"
                    run("label=$(matchpathcon -n -N -f #{quote(contexts)} -m #{kind} -- #{quote(targetPath)}) && chcon -- \"$label\" #{quote(path)}")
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

            private def run(command : String)
                process = @commandLine.runSystemCommand(command: command, asRoot: true, viaChroot: false)

                unless process.success?
                    raise IO::Error.new("Failed to apply security metadata: #{command}")
                end
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

        end

    end

end
