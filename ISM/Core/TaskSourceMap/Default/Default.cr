module ISM
    module Core
        class TaskSourceMap
            module Default
                TargetDeclaration = /^(\s*class\s+Target)\b/
                CompilerPosition = /^(?:In |Syntax error in )(.+\.cr):(\d+):(\d+)$/
                RuntimePosition = /^(.+\.cr):(\d+):(\d+) in '(.+)'$/
                SourceExtension = ".cr"
                ErrorPrefix = "Error: "
                WarningPrefix = "Warning:"
                Instantiation = "instantiating "
                Installer = "Installer"
                Library = "ISM library"
                Generated = "Generated task"
                Compilation = "compilation error"
                Execution = "execution error"
                Command = "System command failed"
                Caller = "Called from"
                Software = "Software: "
                Source = "Source: "
                Line = "Line: "
                Column = "    Column: "
                Function = "    Function: "
                Reason = "Reason: "
                Arrow = " -> "
                Indent = "    "
                LogName = "task-compilation.log"
                ControlCharacters = /[\x00-\x08\x0b-\x1f\x7f]/
            end
        end
    end
end
