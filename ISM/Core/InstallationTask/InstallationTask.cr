module ISM::Core

    # The coordinator shares installation state with the manager without importing CLI handlers.
    class InstallationTask

        include ISM::CommandLine::Context

        def loadPlan(plan : InstallationPlan, requestedSoftwareFullVersionNames : Array(String))
            loadTaskSettings(expectedRoot: plan.text)

            expectedCatalogue = plan.text


            setBuildControls(filesystem: plan.text, processes: plan.text, limits: plan.text, filtering: plan.text,
                             individual: plan.text, restrictions: plan.text, measurement: plan.text, backend: plan.text)

            self.planningSoftware = true

            loadBaseDirectories
            loadPortsDatabase
            loadSoftwareDatabase

            unless catalogueGeneration == expectedCatalogue
                raise IO::Error.new(ISM::CommandLine::CatalogueData::Default::Changed)
            end

            loadInstalledSoftwareDatabase
            loadPendingSoftwareInstallations

            self.requestedSoftwares = requestedSoftwareFullVersionNames.map { |entry| getSoftwareInformation(userEntry: entry) }

            versionReplacements.merge!(plan.mapping)

            plan.count.times do
                securityVersions[{plan.text, plan.text, plan.list}] = plan.text
            end
        rescue failure
            ISM::Error.propagate(failure)
        end
    end
end
