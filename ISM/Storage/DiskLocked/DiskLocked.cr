module ISM::Storage
    class DiskLocked < IO::Error
        getter device : String

        def initialize(@device : String)
            super(Default::LockDiagnostic % @device)
        end
    end
end
