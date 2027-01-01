module ISM

    class Software

        class ChrootMounts

            module Default

                Restricted = %w(nosuid nodev)
                Fresh = {"run" => "tmpfs", "dev/shm" => "tmpfs", "dev/pts" => "devpts", "tmp" => "tmpfs"}
                SharedMemory = "run/shm"
                SharedMode = 0o1777_u32
                SharedPermissions = SharedMode & 0o777
                MountMode = 0o755_u32
                TopLevel = {"dev", "proc", "sys", "run"}
                UnsafeTarget = "Unexpected chroot mount or unsafe directory at %s."
                CurrentDirectory = -100
                NoFollow = 0x100
                UniqueMountId = 0x4000_u32
            end
        end
    end
end
