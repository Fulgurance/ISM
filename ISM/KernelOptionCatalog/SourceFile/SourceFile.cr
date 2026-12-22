module ISM
    class KernelOptionCatalog
        private struct SourceFile

            getter file : File
            getter path : String
            getter scopes : Array(Scope)
            getter inheritedScopeCount : Int32

            def initialize(@file : File, @path : String, @scopes : Array(Scope), @inheritedScopeCount : Int32)
            end

            def copy_with(file _file = @file, path _path = @path, scopes _scopes = @scopes, inheritedScopeCount _inheritedScopeCount = @inheritedScopeCount)
                return self.class.new(file: _file, path: _path, scopes: _scopes, inheritedScopeCount: _inheritedScopeCount)
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

        end
    end
end
