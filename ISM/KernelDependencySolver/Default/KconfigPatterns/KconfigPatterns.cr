module ISM
    module KernelDependencySolver
        module Default
            module KconfigPatterns
                ConditionValue = /\A(?:[A-Za-z0-9_]+|-?[0-9]+|"(?:\\.|[^"\\])*")\z/
                EnabledSetting = /\ACONFIG_([A-Za-z0-9_]+)=([nmy])\z/
                ConfigAssignment = /\ACONFIG_([A-Za-z0-9_]+)=/
                DisabledSetting = /\A# CONFIG_([A-Za-z0-9_]+) is not set\z/
                SymbolName = /\A[A-Za-z0-9_]*[A-Za-z_][A-Za-z0-9_]*\z/
            end
        end
    end
end
