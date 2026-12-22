module ISM
    module Core
        module Notification
            struct InstallationResult

                getter name : String
                getter version : String
                getter buildTime : Time::Span

                def initialize(@name : String, @version : String, @buildTime : Time::Span)
                end

                def copy_with(name _name = @name, version _version = @version, buildTime _buildTime = @buildTime)
                    return self.class.new(name: _name, version: _version, buildTime: _buildTime)
                rescue ismFailure
                    ISM::Error.propagate(ismFailure)
                end

            end
        end
    end
end
