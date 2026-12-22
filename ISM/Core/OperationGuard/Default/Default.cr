module ISM
    module Core
        module OperationGuard
            module Default

                Directory = "/run/#{CommandLine::Default::Name}"
                LockFilename = "operation.lock"
                UnsafePathText = "The ISM operation lock path is unsafe: %s"

            end
        end
    end
end
