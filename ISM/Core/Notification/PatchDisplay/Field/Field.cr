module ISM
    module Core
        module Notification
            class PatchDisplay
                # Keep uncoloured values for comparison and column measurement.
                struct Field

                    getter label : String
                    getter value : String
                    getter colour : ISM::Core::Colour::Value

                    def initialize(@label, @value, @colour)
                    end

                end
            end
        end
    end
end
