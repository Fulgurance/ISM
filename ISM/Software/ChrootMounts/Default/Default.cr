module ISM
    class Software
        class ChrootMounts
            module Default
                Mount = "/usr/bin/mount"
                Unmount = "/usr/bin/umount"
                Install = "/usr/bin/install"
                Targets = {"dev", "dev/pts", "proc", "sys", "run", "dev/shm"}
                TopLevel = {"dev", "proc", "sys", "run"}
                UnsafeTarget = "Unexpected chroot mount or unsafe directory at %s."
                MountFailure = "Could not prepare %s (%s). %s"
                RollbackFailure = "Could not undo the mount at %s. %s"
                UnsafeRecord = "Cannot trust the chroot mount record at %s."
                RecordName = "chroot-%s.inf"
                CurrentDirectory = -100
                NoFollow = 0x100
                UniqueMountId = 0x4000_u32
                CreateOnly = 1
                RuntimeAttribute = "user.ism.runtime"
                TokenBytes = 32
            end
        end
    end
end
