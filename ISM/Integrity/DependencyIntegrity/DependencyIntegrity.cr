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
        when Policy::Copy, Policy::FsFiles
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

        if method == Policy::Verity && !Core::Linux::DeviceMapper.verityAvailable?(control: Policy::MapperControl)
            return Policy::DmUnavailable
        end

        if (method == Policy::FsImage || method == Policy::FsFiles) && cache && !Core::Linux::FsVerity.supported?(directory: cache)
            return Policy::FsUnavailable
        end

        if method == Policy::FsFiles && cache && !Core::Linux::Immutable.supported?(directory: cache)
            return Core::Linux::Immutable::Default::Unavailable
        end

        nil
    rescue failure
        ISM::Error.propagate(failure)
    end

    def self.attachment(method, rules, previous)
        choices = rules.allowed(method: method)

        if previous && previous.selected.name == method && choices.includes?(previous.attachment)
            choices = [previous.attachment] | choices
        end

        reasons = [] of String

        choices.each do |item|
            reason = if item == Policy::Direct
                         Core::Linux::Mount.fileSupported? ? nil : Core::Linux::Mount::Default::Unsupported
                     else
                         Core::Linux::LoopDevice.unavailable
                     end

            if reason
                reasons << reason
            else
                return {item, reasons.join(", ")}
            end
        end

        {"", reasons.empty? ? Policy::NoAttachment : reasons.join(", ")}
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
