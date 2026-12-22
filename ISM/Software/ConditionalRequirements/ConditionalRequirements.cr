module ISM
    class Software
        module ConditionalRequirements
            alias Conditions = Hash(Tuple(Bool, Int32), Array(ComponentCondition))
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

            private def effective(entries : Array(T), kernel : Bool, enabled = true) : Array(T) forall T
                guards = @conditions

                unless guards
                    return entries
                end

                result = [] of T

                entries.each_with_index do |entry, index|
                    chain = guards[{kernel, index}]?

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
