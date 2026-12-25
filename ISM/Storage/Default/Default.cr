module ISM
    module Storage
        module Default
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
            Flags = %w(withLvm withReinitialisation withSanitisation simulate)
            Unsafe = "Unsafe or unavailable storage target"
            Mismatch = "Storage identity changed. Inspect the target with ism storage show."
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
