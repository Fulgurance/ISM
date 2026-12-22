module ISM
    class Core::PortProgress
        module Default
            Seconds = "%d s"
            Minutes = "%d min %02d s"
            Hours = "%d h %02d min %02d s"
            Checking = "Checking registered ports"
            Local = "Checking local ports"
            Remote = "Synchronizing remote ports"
            Results = "Checking synchronization results"
            Catalogue = "Reading the software catalogue"
            LocalLabel = "Local ports: "
            RemoteLabel = "Remote ports: "
            SuccessLabel = "Successfully synchronized: "
            FailureLabel = "Failed synchronizations: "
            ActiveLabel = "Active synchronizations: "
            PortLabel = "Current port: "
            SoftwareLabel = "Current software: "
            CountLabel = "Software processed: "
            RemainingLabel = "Ports remaining: "
            ProcessedLabel = "Ports processed: "
        end
    end
end
