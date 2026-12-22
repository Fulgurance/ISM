module ISM
    class Software
        class EnvironmentVariable

            include ISM::Core::Data::Exportable

            getter name : String
            getter value : String

            def initialize(@name = String.new, @value = String.new)
            end

            # Check both CLI input and manually edited settings before passing values to a build.
            def validate
                if !Default::NamePattern.matches?(@name) || Default::Reserved.includes?(@name) || @name.starts_with?("ISM_")
                    raise ArgumentError.new(Default::InvalidVariable % @name.inspect)
                end

                if Default::InvalidValue.matches?(@value)
                    raise ArgumentError.new(Default::InvalidText)
                end
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

        end
    end
end
