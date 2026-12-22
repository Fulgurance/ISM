module ISM
    module Core
        module Notification
            def self.resumingBuild(duration : Time::Span)
                runningProcess(Software::InstallationCheckpoint::Default::Resume)
                runningSubProcess(Software::InstallationCheckpoint::Default::Previous)
                runningSubProcess(Software::InstallationCheckpoint::Default::Duration + installationDuration(duration).colorize(Colour::Default::Amber).to_s)
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            def self.checkpointWarning(message : String, reason : String? = nil)
                marker = Default::ProcessNotificationCharacters.colorize(Colour::Default::Amber)
                puts "#{marker} #{message}"
                if reason
                    runningSubProcess(Software::InstallationCheckpoint::Default::Reason + reason.colorize(Colour::Default::Amber).to_s)
                end
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end
        end
    end
end
