module ISM
    module Core
        module Notification

            # Show catalogue rules only. This command never reads permissions from the live system.
            def self.securityMap(software : ISM::Software::Information, map : ISM::Software::SecurityMap)
                SecurityMapDisplay.new(map: map).show(software: software)
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

        end
    end
end
