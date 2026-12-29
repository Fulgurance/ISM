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
            D::SharedImageTools + [D::Verity, D::Mapper]
        when Policy::FsImage
            D::SharedImageTools
        when Policy::Copy, Policy::FsFiles, Policy::Fuse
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

    def self.builder(format)
        case format
        when Policy::Squash
            D::SquashBuilder
        when Policy::Erofs
            D::ImageBuilder
        else
            raise ArgumentError.new(Policy::InvalidFormat)
        end
    rescue failure
        ISM::Error.propagate(failure)
    end

    def self.attachment(method, rules, previous, acl = false)
        choices = rules.allowed(method: method)

        if previous && previous.selected.name == method && choices.includes?(previous.attachment)
            choices = [previous.attachment] | choices
        end

        reasons = [] of String

        rules.imageFormats.each do |format|
            squash = format == Policy::Squash

            if squash && acl
                reasons << Policy::AclReason
                next
            end

            if missing = ISM::Integrity.builderMissing(format: format)
                reasons << missing
                next
            end

            unless Core::Linux::Mount.supported?(squash: squash)
                reasons << Policy::NoKernel % format
                next
            end

            choices.each do |item|
                if squash && item == Policy::Direct
                    next
                end

                reason = if item == Policy::Direct
                             Core::Linux::Mount.fileSupported? ? nil : Core::Linux::Mount::Default::Unsupported
                         else
                             Core::Linux::LoopDevice.unavailable
                         end

                if reason
                    reasons << reason
                else
                    return {item, format, reasons.uniq.join(", ")}
                end
            end
        end

        {"", "", reasons.empty? ? Policy::NoAttachment : reasons.uniq.join(", ")}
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
