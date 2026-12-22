module ISM
    module Core
        module InstallerChecksums
            private class StateCheck < Crystal::Visitor
                getter safe = true

                def visit(node : Crystal::InstanceVar)
                    unless Default::State.includes?(node.name)
                        @safe = false
                    end
                    false
                rescue ismFailure
                    ISM::Error.propagate(ismFailure)
                end

                def visit(node : Crystal::Call)
                    if Default::Unsafe.includes?(node.name)
                        @safe = false
                    end
                    true
                rescue ismFailure
                    ISM::Error.propagate(ismFailure)
                end

                def visit(node : Crystal::ASTNode)
                    true
                rescue ismFailure
                    ISM::Error.propagate(ismFailure)
                end
            end
        end
    end
end
