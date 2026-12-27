module ISM
    class Software
        module ConditionalRequirements
            alias Conditions = Hash(Tuple(Bool, Int32), Array(ComponentCondition))
            property declaredBuildDependencies = Array(Software::Dependency).new

            # Negative indices keep build conditions independent of runtime and kernel entries.
            def buildRequirements(enabled = true)
                entries = effective(entries: @declaredBuildDependencies, kernel: false, enabled: enabled, build: true)

                Ism.registry.expand(entries: entries)
            rescue failure
                ISM::Error.propagate(failure)
            end

            property conditions : Conditions?

            # The graph indexes all alternatives. Installation records use only effective requirements.
            def declaredKernelDependencies
                @kernelDependencies
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            def declaredDependencies
                @dependencies
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            private def effective(entries : Array(T), kernel : Bool, enabled = true, build = false) : Array(T) forall T
                guards = @conditions

                unless guards
                    return entries
                end

                result = [] of T

                entries.each_with_index do |entry, index|
                    chain = guards[{kernel, build ? -1 - index : index}]?

                    if !chain || (enabled && chain.all?(&.satisfied?))
                        result << entry
                    end
                end
                result
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end
        end
    end
end
