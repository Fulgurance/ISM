module ISM
    module Option
        class Environment
            module Default
                Short = "-e"
                Name = "environment"
                Description = "Inspect environment providers and manage administrator preferences."
                Usage = "ism environment [command]"
                Heading = "Environment"
                Show = "show"
                Search = "search"
                Set = "set"
                Reset = "reset"
                Example = "ism environment search java"
                Change = "Environment modification"
                Variable = "Variable"
                Provider = "Provider"
                Scope = "Scope"
                Origin = "Origin"
                User = "Administrator"
                Automatic = "Automatic"
                Previous = "Previous"
                New = "New"
                Question = "Apply this modification?"
                Unchanged = "No changes needed"
                Missing = "No matching environment variables"
                Login = "Changes apply to new login sessions"
                Build = "Run ism plan resolve to review affected builds"
                Scopes = {Registry::Declaration::System => "System environment", Registry::Default::Build => "Build environment"}
            end
        end
    end
end
