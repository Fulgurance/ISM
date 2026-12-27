class ISM::InstallerAnalyser::WorkerPlan < Crystal::Visitor

    @calls = Hash(String, Set(String)).new { |table, name| table[name] = Set(String).new }
    @method = String.new

    def visit(node : Crystal::ASTNode)
        true
    rescue failure
        ISM::Error.propagate(failure)
    end

    def visit(node : Crystal::Def)
        @method = node.name
        @calls[@method]
        true
    rescue failure
        ISM::Error.propagate(failure)
    end

    def visit(node : Crystal::Call)
        if !node.obj || node.obj.is_a?(Crystal::InstanceVar)
            @calls[@method] << node.name
        end

        true
    rescue failure
        ISM::Error.propagate(failure)
    end

    # Only helpers reachable from the current phase may add operations.
    def permissions
        result = Hash(String, Array(String)).new

        ISM::InstallerAnalyser::Default::Hooks.each do |phase|
            pending = [phase]
            seen = Set(String).new
            methods = Set(String).new

            unless @calls.has_key?(phase)
                methods << phase
            end

            while name = pending.pop?
                unless seen.add?(name)
                    next
                end

                @calls[name].each do |call|
                    if call == ISM::InstallerAnalyser::Default::ParentCall
                        methods << phase
                    elsif ISM::InstallerAnalyser::Default::API.includes?(call)
                        methods << call
                    elsif @calls.has_key?(call)
                        pending << call
                    end
                end
            end

            result[phase] = methods.to_a.sort
        end

        result
    rescue failure
        ISM::Error.propagate(failure)
    end

end
