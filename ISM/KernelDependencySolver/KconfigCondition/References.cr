module ISM
    module KernelDependencySolver
        class KconfigCondition
            # Lists distinct symbols that must be assigned before evaluating the tree.
            # Example: USB && (USB || y) returns ["USB"].
            def referencedSymbols : Array(String)
                if operator == Default::UnresolvedScalar
                    return [Default::UnresolvedScalarReference]
                end

                if operator == "VALUE"
                    if tristateConstant
                        [] of String
                    else
                        [value]
                    end
                else
                    children.flat_map { |condition| condition.referencedSymbols }.uniq
                end
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end
        end
    end
end
