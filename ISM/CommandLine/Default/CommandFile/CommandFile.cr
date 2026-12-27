module ISM

    class CommandLine

        module Default

            module CommandFile

                CloseOnExec = 1_u32
                AllowSealing = 2_u32
                AddSeals = 1033
                SealWriteGrowShrinkAndSeals = 15
                Shell = "/bin/bash"
                Chroot = {"/usr/sbin/chroot", "/usr/bin/chroot"}
            end
        end
    end
end
