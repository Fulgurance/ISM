module ISM::Core::Environment
    module Default
        Name = "ISM Environment"
        LoginProfile = "/profile"
        Scripts = "*.sh"
        ProviderInUse = "Reset %s before uninstalling its selected provider"
        Preferences = "Environment.inf"
        Profile = "/etc/profile.d/ism.sh"
        Marker = "Login.sha256"
        Changed = "Review administrator changes to %s before updating the environment"
        Conflict = "Multiple providers for %s. Select an installed value with ism environment set"
        Missing = "The selected provider for %s is unavailable. Run ism environment reset %s"
        InvalidChoice = "Choose an installed system directory or a permitted compiler flag"
        AllowedFlags = /\A-(?:O[0123sg]|pipe|g[0-3]?|f(?:no-)?omit-frame-pointer|march=(?:native|x86-64(?:-v[234])?))(?: -(?:O[0123sg]|pipe|g[0-3]?|f(?:no-)?omit-frame-pointer|march=(?:native|x86-64(?:-v[234])?)))*\z/
        Export = "export %s='%s'\n"
        Append = "pathappend '%s'\n"
        Administrator = "User"
        Component = "Component"
        Pending = "Build settings changed for %d installed packages"
        Empty = "Unset"
    end
end
