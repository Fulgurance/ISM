module ISM
    class Software
        private struct DownloadDisplayName

            getter name : String
            getter extension : String

            def initialize(@name : String, @extension : String)
            end

            def copy_with(name _name = @name, extension _extension = @extension)
                return self.class.new(name: _name, extension: _extension)
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

        end
    end
end
