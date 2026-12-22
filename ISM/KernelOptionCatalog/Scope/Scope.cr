module ISM
    class KernelOptionCatalog
        struct Scope

            getter kind : String
            getter conditions : Array(String)

            def initialize(@kind : String, @conditions : Array(String))
            end

            def copy_with(kind _kind = @kind, conditions _conditions = @conditions)
                return self.class.new(kind: _kind, conditions: _conditions)
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

        end
    end
end
