module ISM
    class Software
        struct ComponentCondition
            class Failure < ArgumentError
                getter code : Int32

                def initialize(message, @code = Core::ExitCode::DependencyResolutionFailure)
                    super(message)
                end
            end
        end
    end
end
