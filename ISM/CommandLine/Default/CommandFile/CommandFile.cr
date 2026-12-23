module ISM
    class CommandLine
        module Default
            module CommandFile
                CloseOnExec = 1_u32
                AllowSealing = 2_u32
                AddSeals = 1033
                SealWriteGrowShrinkAndSeals = 15
                Unshare = "/usr/bin/unshare"
                Network = %w(--net --)
                UserNetwork = %w(--user --map-current-user --net --)
                Shell = "/bin/bash"
                Chroot = {"/usr/sbin/chroot", "/usr/bin/chroot"}
            end
        end
    end
end
