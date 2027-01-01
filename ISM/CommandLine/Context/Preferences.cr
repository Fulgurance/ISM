module ISM::CommandLine::Context

    @environmentPreferences : Hash(String, String)?
    @globalBuild : Hash(String, String)?

    def environmentPreferences
        @environmentPreferences ||= Core::Environment.preferences(root: File.realpath(@hostSettings.targetPath))
    rescue ismFailure
        ISM::Error.propagate(ismFailure)
    end

    def globalBuild
        @globalBuild ||= Core::Environment::Resolution.new.resolve(providers: @installedSoftwares,
            scope: Core::Environment::Default::Build, preferences: environmentPreferences,
            root: @hostSettings.targetPath, verify: true).values
    rescue ismFailure
        ISM::Error.propagate(ismFailure)
    end

    def refreshEnvironment(choices = environmentPreferences)
        @globalBuild = nil
        root = File.realpath(@hostSettings.targetPath)

        Core::Security.runAsSuperUser(propagate: true) do
            Core::Environment.publish(root: root, providers: @installedSoftwares, choices: choices)
        end
    rescue ismFailure
        ISM::Error.propagate(ismFailure)
    end
end
