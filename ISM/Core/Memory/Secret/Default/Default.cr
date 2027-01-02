module ISM::Core::Memory

    class Secret

        module Default

            Limit = 65536
            Canary = 16
            Hidden = "[hidden]"
            Failure = "Confidential memory protection failed"
            Locked = "Cannot lock confidential memory. Check the locked memory limit and ConfidentialMemory policy."
            Warning = "ConfidentialMemory reduced. Unlocked secrets may reach swap."
            Busy = "Confidential memory is closed or in use"
            Missing = "Libsodium unavailable for ConfidentialMemory"
            Writable = 3
            ReadOnly = 1
            Inaccessible = 0
            AnonymousPrivate = 34
            NoDump = 16
            NoFork = 10
            Library = "libsodium.so.26"
        end
    end
end
