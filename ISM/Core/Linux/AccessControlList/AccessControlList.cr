module ISM::Core::Linux::AccessControlList

    @@handle : Void*?

    def self.apply(path : String, entries : String, directoryDefault : Bool) : Bool
        handle = @@handle ||= Metadata.library(name: Default::Library)

        if handle.null? || (directoryDefault && !Dir.exists?(Metadata::Default::Descriptors))
            return false
        end

        parse = Proc(UInt8*, Void*).new(Metadata.symbol(handle: handle, name: "acl_from_text"), Pointer(Void).null)
        release = Proc(Void*, Int32).new(Metadata.symbol(handle: handle, name: "acl_free"), Pointer(Void).null)
        acl = parse.call(entries.to_unsafe)

        if acl.null?
            raise IO::Error.from_errno(Default::Failure % path)
        end

        begin
            Metadata.withFile(path: path) do |fd|
                if directoryDefault
                    apply = Proc(UInt8*, Int32, Void*, Int32).new(Metadata.symbol(handle: handle, name: "acl_set_file"), Pointer(Void).null)
                    descriptor = File.join(Metadata::Default::Descriptors, fd.to_s)
                    result = apply.call(descriptor.to_unsafe, Default::DirectoryDefault, acl)
                else
                    set = Proc(Int32, Void*, Int32).new(Metadata.symbol(handle: handle, name: "acl_set_fd"), Pointer(Void).null)
                    result = set.call(fd, acl)
                end

                unless result.zero?
                    raise IO::Error.from_errno(Default::Failure % path)
                end
            end
        ensure
            release.call(acl)
        end

        true
    rescue failure
        ISM::Error.propagate(failure)
    end
end
