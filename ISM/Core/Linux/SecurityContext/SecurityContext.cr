module ISM::Core::Linux::SecurityContext

    @@handle : Void*?

    # Target policy parsing stays outside the privileged manager.
    def self.apply(path : String, label : String) : Bool
        handle = @@handle ||= Metadata.library(name: Default::Library)

        if handle.null?
            return false
        end

        if label.empty? || label.includes?('\0')
            raise ArgumentError.new(Default::Failure % path)
        end

        set = Proc(Int32, UInt8*, Int32).new(Metadata.symbol(handle: handle, name: "fsetfilecon"), Pointer(Void).null)

        Metadata.withFile(path: path) do |fd|
            unless set.call(fd, label.to_unsafe).zero?
                raise IO::Error.from_errno(Default::Failure % path)
            end
        end

        true
    rescue failure
        ISM::Error.propagate(failure)
    end
end
