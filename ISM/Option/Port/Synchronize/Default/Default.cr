module ISM
    module Option
        class Port
            class Synchronize
                module Default
                    Heading = "Port synchronisation"

                    ShortText = "-sy"
                    LongText = "synchronize"
                    Description = "Refresh the software catalogue from remote ports and local directories."
                    Usage = "#{CommandLine::Default::Name} port synchronize"
                    Examples = Array(String){"#{CommandLine::Default::Name} port synchronize"}
                    SynchronizationTitle = "Port synchronization: "
                    SynchronizationDoneText = "Done!"
                    SynchronizedText = "The database is synchronized"
                    SynchronizationFailedText = "Failed!"
                    PortFailureReasonText = "%s\nReason: %s"
                    LocalPortFailureReasonText = "%s from %s\nReason: %s"
                    GitAccessAdvicePattern = /Please make sure you have the correct access rights(?:\r?\n| )and the repository exists\./
                    UnknownSynchronizationFailureText = "No further details were reported."
                    NewPortsText = "New port checkouts:"
                    DeletedPortsText = "Removed port checkouts:"
                    OpenedPortsText = "Open ports"
                    LocalPortsText = "Local"
                    RemotePortsText = "Remote"
                    TotalSynchronizedPortsText = "Synchronised"
                    FailedPortsText = "Failed"
                    TotalAvailableSoftwaresText = "Available %s:"

                end
            end
        end
    end
end
