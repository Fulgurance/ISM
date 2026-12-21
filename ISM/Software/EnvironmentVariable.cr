module ISM

    class Software

        class EnvironmentVariable

            module Default
                NamePattern = /\A[A-Za-z_][A-Za-z0-9_]*\z/
                InvalidValue = /[[:cntrl:]]/
                Reserved = {"HOME", "PATH", "IFS", "SHELL", "BASH_ENV", "ENV", "SHELLOPTS", "BASHOPTS", "CDPATH", "LD_PRELOAD", "LD_AUDIT", "LD_LIBRARY_PATH", "GCONV_PATH", "PS4"}
                InvalidVariable = "Invalid or reserved build variable %s."
                InvalidText = "A build value must be a single line without control characters."
            end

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
