module ISM::Integrity::DependencyIntegrity

    alias Policy = Core::Security::Policy::Default
    alias D = ISM::Integrity::Default

    # Reserve the SHA-512 tree and a block for the header or filesystem metadata.
    def self.treeSize(bytes : Int64)
        blocks = (bytes + D::ImageBlock - 1) // D::ImageBlock
        total = 1_i64

        while blocks > 1
            blocks = (blocks + D::ImageFanout - 1) // D::ImageFanout
            total += blocks
        end

        total * D::ImageBlock
    rescue failure
        ISM::Error.propagate(failure)
    end

    def self.tools(method)
        case method
        when Policy::Verity
            D::ImageTools
        when Policy::FsImage
            D::SharedImageTools
        when Policy::Copy
            [D::ElfReader]
        else
            raise ArgumentError.new(Policy::InvalidMethod)
        end
    rescue failure
        ISM::Error.propagate(failure)
    end

    def self.unavailable(method, cache)
        if method == Policy::Copy
            return nil
        end

        if reason = Core::Linux::LoopDevice.unavailable
            return reason
        end

        if method == Policy::Verity && !Core::Linux::DeviceMapper.verityAvailable?(control: Policy::MapperControl)
            return Policy::DmUnavailable
        end

        if method == Policy::FsImage && cache && !Core::Linux::FsVerity.supported?(directory: cache)
            return Policy::FsUnavailable
        end

        nil
    rescue failure
        ISM::Error.propagate(failure)
    end

    def self.prepare(method, data, size, &)
        case method
        when Policy::FsImage
            FsVerityImage.prepare(data: data, size: size)
        when Policy::Verity
            DmVerity.prepare(data: data, size: size) { |arguments| yield arguments }
        else
            raise ArgumentError.new(Policy::InvalidMethod)
        end
    rescue failure
        ISM::Error.propagate(failure)
    end

    def self.verify(method, image, path, offset, hash, salt, preverify, &)
        case method
        when Policy::FsImage
            FsVerityImage.verify(image: image, size: offset, hash: hash, preverify: preverify)
        when Policy::Verity
            if preverify
                DmVerity.verify(path: path, offset: offset, hash: hash, salt: salt) { |arguments| yield arguments }
            end
        else
            raise ArgumentError.new(Policy::InvalidMethod)
        end
    rescue failure
        ISM::Error.propagate(failure)
    end
end
