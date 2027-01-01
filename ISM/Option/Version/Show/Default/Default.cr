module ISM

    module Option

        class Version

            class Show

                module Default

                    Identity = {{ run("../Identity.cr") }}
                    Branch = "Branch"
                    Snapshot = "Snapshot"
                    Revision = "Revision"
                    Head = "HEAD"
                    Detached = "Detached"
                    Checkout = "Checkout"
                    Modified = "Local changes"
                    Unverified = "Status unavailable"
                    Source = "Source ID"
                    Length = 24

                    ShortText = "-s"
                    LongText = "show"
                    Description = "Display the current #{CommandLine::Default::Name} version."
                    Usage = "#{CommandLine::Default::Name} version show"
                    Examples = Array(String){"#{CommandLine::Default::Name} version show"}

                end
            end
        end
    end
end
