class ISM::Software::Configuration
    class Store
        module Messages
            NoCreation = "The provider does not allow creation of %s"
            Permissions = "Unable to preserve the configuration permissions"
            Private = "A secret requires a private file with no group or public permissions"
            Refused = "Configuration ownership was not accepted"
            Adopt = "Manage the existing unregistered file %s?"
            User = "User"
            Created = "Created configuration file %s"
        end
    end
end
