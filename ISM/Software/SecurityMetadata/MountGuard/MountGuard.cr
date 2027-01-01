module ISM
    class Software
        class SecurityMetadata
            # Compares the target's expected mounts with the live namespace.
            class MountGuard

                getter mounts : Array(MountedFilesystem)
                @protected = Array(String).new
                @sweepExcluded = Array(String).new
                @reported = Set(String).new
                @checkedParents = Set(String).new

                def initialize(root : String, reportSkippedMounts : Bool = true)
                    initialize(root: root, mountInfo: Core::Linux::Mount.mountInfo,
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
                        actual = mount.source

                        if actual.starts_with?(Core::Linux::Mount::Default::Descriptors + "/")
                            actual = ISM::Storage::Discovery.devicePath(source: actual, number: mount.device, kind: mount.type, path: mount.point)
                        end

                        actualDevice = resolvedDevice(path: actual)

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
        end
    end
end
