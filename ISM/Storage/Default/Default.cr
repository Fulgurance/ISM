module ISM
    module Storage
        module Default
            Parent = "/mnt"
            Child = %r{\A/mnt/[A-Za-z0-9_+-][A-Za-z0-9_.+-]*\z}
            RootId = "0"
            RootOwner = "root:root"
            Mode = 0o755_u32
            PrivateMode = 0o700
            SharedWrite = 0o022
            DirectoryFlags = LibC::O_RDONLY | LibC::O_NOFOLLOW | LibC::O_CLOEXEC | LibC::O_NONBLOCK | 0o200000
            Attributes = {"system.posix_acl_access", "system.posix_acl_default"}
            DirectoryHeading = "Installation directory"
            UnsafeParent = "Unsafe parent"
            Ownership = "Owner"
            Permissions = "Permissions"
            ModeText = "%04o"
            CreateDirectory = "Create this directory?"
            CreateNotice = "    Only the empty directory will be created."
            RepairDirectory = "Update ownership and permissions?"
            RepairNotice = "    Only %s will change. The disk will stay untouched."
            Vacant = "Empty and unmounted"
            Absent = "Missing"
            Comparison = "                    Current                 Proposed"
            ParentNotice = "    ISM will leave the parent directory unchanged."
            ParentError = "The parent must belong to root and deny writes by group and others."
            Restricted = "Automatic setup requires an empty unmounted directory owned by you, root or ism directly under /mnt."
            CheckFailed = "Directory changed or unavailable. Check the target and retry."
            CustomAccess = "Review the directory ACL or special permissions manually."
            TerminalRequired = "An interactive terminal is required to confirm directory changes."
            State = "/var/lib/ism-storage"
            GiB = 1_i64 << 30
            MiB = 1_i64 << 20
            DiskPath = %r{\A/dev/[a-zA-Z0-9._+-]+\z}
            Destination = %r{\A/(?:[A-Za-z0-9_+-][A-Za-z0-9_.+-]*/?)*\z}
            Mounts = "/proc/self/mountinfo"
            Environment = {"LC_ALL" => "C", "PATH" => "/usr/sbin:/usr/bin:/sbin:/bin"}
            FileSystems = {"Ext4" => "mkfs.ext4", "Btrfs" => "mkfs.btrfs", "Fat32" => "mkfs.fat", "Xfs" => "mkfs.xfs", "F2fs" => "mkfs.f2fs", "Bcachefs" => "bcachefs", "Ntfs" => "mkntfs", "Squashfs" => "mksquashfs"}
            Create = %w(Ext4 Btrfs)
            Layout = %w(withMountPoint withFileSystem withEncryption withSwap withSwapFile withBootMode withPartitionTable withEfiSize)
            Flags = %w(withLvm withReinitialisation withSanitisation)
            Unsafe = "Unsafe or unavailable storage target"
            Mismatch = "Storage identity changed. Inspect the target with ism storage show."
            MountFlags = %w(nodev noexec nosuid nosymfollow)
            MountOptions = {"vfat" => "umask=0077", "ext4" => "defaults", "btrfs" => "subvolid=5"}
            Registration = "registration"
            FatTypes = %w(vfat msdos exfat)
            InvalidRoot = "A FAT filesystem cannot serve as the installation root. Select a Linux filesystem."
            Changed = "Registered storage differs"
            Adopt = "Use these mounts instead of the registered storage?"
            Actions = {"Restore the registered storage", "Prepare a new storage configuration", "Cancel"}
            CancelChoice = "[3]"
            PendingTitle = "Pending storage plan"
            PlannedAction = "Planned action"
            Reinitialise = "Reinitialise disk"
            PrepareDisk = "Prepare disk"
            UnknownModel = "Unknown"
            Discard = "Discard pending storage changes?"
            DiscardScope = "    Only the pending storage plan will be discarded."
            Preserved = "    Existing partitions, files and storage registration will stay unchanged."
            Register = "Register this storage for the selected root path?"
            Table = " / GPT"
            AutomaticEfi = "Uefi"
            Action = "Choose an action"
            Notice = "    The new registration will replace this one after preparation."
            Recovery = "Registered storage is inactive"
            Manual = "Mount the registered filesystems manually, then retry."
            Prepare = "Run ism storage plan to prepare a replacement. Registration is unchanged."
            Replace = "Replace the registered storage when this plan succeeds?"
            Confirm = "Confirm this storage plan?"
            Revise = "Replace the pending storage plan?"
            Missing = "Target storage is inactive. Mount the registered filesystems before continuing."
            NoTarget = "No mounted target. Use ism storage plan or select an existing mounted root."
            Pending = "Storage changes pending. Run ism plan resolve."
            FSKey = "Component:FileSystem"
            Role = "FileSystem"
            Section = "CAPABILITIES"
            PendingFile = "Pending.inf"
            ActiveFile = "Storage.inf"
            Journal = "Transaction.inf"
            FS = "Storage.FileSystem."
            Lvm = "Storage.Volume.Lvm"
            Encryption = "Storage.Encryption.Luks2"
            Layers = "Layers.inf"
        end
    end
end
