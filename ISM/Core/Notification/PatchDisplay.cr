module ISM
    module Core
        module Notification

            # Return a failing status after displaying all mismatches, including excluded patches.
            def self.showPatches(software : ISM::Software::Information, installed : ISM::Software::Information?) : Bool
                return PatchDisplay.new(software: software).show(installed: installed)
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

        end
    end
end
