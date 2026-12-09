module ISM

    class AvailableKernel

        getter name : String
        getter options : Array(ISM::KernelOption)

        def initialize(@name = String.new, @options = Array(ISM::KernelOption).new)
        end

    end

end
