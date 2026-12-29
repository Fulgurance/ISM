module ISM::Core::Linux::DeviceMapper

    # Query the individual target so Linux can autoload a modular dm-verity.
    def self.verityAvailable?(control)
        query = LibC::VerityTargetQuery.new
        query.major = Default::MapperVersion
        query.bytes = sizeof(LibC::VerityTargetQuery).to_u32
        query.start = Default::MapperHeader
        name = Default::TargetName.to_slice
        target = query.name

        target.to_slice.copy_from(name)

        query.name = target

        File.open(filename: control, mode: "r+") do |file|
            unless file.info.type == File::Type::CharacterDevice
                raise IO::Error.new(Default::TargetFailure)
            end

            if LibC.deviceControl(fd: file.fd, request: Default::MapperQuery, argument: pointerof(query)).negative?
                if Errno.value == Errno::EINVAL
                    return false
                end

                raise IO::Error.from_errno(Default::TargetFailure)
            end
        end

        unless query.major == Default::MapperVersion && query.bytes > Default::MapperHeader &&
               query.result.to_slice[Default::TargetOffset, name.size] == name
            raise IO::Error.new(Default::TargetFailure)
        end

        true
    rescue failure
        ISM::Error.propagate(failure)
    end
end
