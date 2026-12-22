module ISM
    class Software
        class EnvironmentVariable
            module Default
                NamePattern = /\A[A-Za-z_][A-Za-z0-9_]*\z/
                InvalidValue = /[[:cntrl:]]/
                Reserved = {"HOME", "PATH", "IFS", "SHELL", "BASH_ENV", "ENV", "SHELLOPTS", "BASHOPTS", "CDPATH", "LD_PRELOAD", "LD_AUDIT", "LD_LIBRARY_PATH", "GCONV_PATH", "PS4"}
                InvalidVariable = "Invalid or reserved build variable %s."
                InvalidText = "A build value must be a single line without control characters."
            end
        end
    end
end
