module ISM
    module KernelDependencySolver
        # A small catalog entry. A setting of n is allowed even if its dependency fails.
        struct KernelFeature

            getter name : String
            getter modular : Bool
            getter dependency : KconfigCondition
            getter exactValue : String?

            def initialize(@name : String, @modular : Bool, @dependency : KconfigCondition, @exactValue : String? = nil)
            end

            # Parses a dependency and creates a feature catalog entry.
            # Example: KernelFeature.define("CAMERA", modular: true, dependsOn: "USB").
            def self.define(name : String, modular : Bool = false, dependsOn : String = "y") : self
                new(name: name, modular: modular, dependency: KernelDependencySolver.parseKconfigConditions(conditions: dependsOn))
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            def copy_with(name _name = @name, modular _modular = @modular, dependency _dependency = @dependency, exactValue _exactValue = @exactValue)
                return self.class.new(name: _name, modular: _modular, dependency: _dependency, exactValue: _exactValue)
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

        end
    end
end
