module ISM
    module Core
        class TaskWorkspace
            module Default
                Base = "/var/lib/ism-tasks"
                Job = /\Atask-[0-9a-f]{32}\z/
                Build = "build"
                Execution = "execution"
                Compiler = "/usr/bin/crystal"
                SetPrivileges = {"/usr/bin/setpriv", "/usr/sbin/setpriv"}
                Remove = "/usr/bin/rm"
                Cache = "compiler-cache"
                Environment = {"PATH" => "/usr/bin:/usr/sbin:/bin:/sbin", "HOME" => "/var/lib/ism"}
            end
        end
    end
end
