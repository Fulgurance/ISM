module ISM::Integrity::DependencyIntegrity::FsVerityImage

    def self.prepare(data, size)
        Core::Linux::LoopDevice.withImage(path: data, size: size) do |image|
            evidence = Core::Linux::FsVerity.enable(file: image)

            {size, evidence.digest, evidence.salt}
        end
    rescue failure
        ISM::Error.propagate(failure)
    end

    def self.verify(image, size, hash, preverify)
        Core::Linux::FsVerity.verify(file: image, expectedDigest: hash)

        if preverify
            buffer = Bytes.new(D::ImageScanBuffer)
            remaining = size

            while remaining > 0
                count = Math.min(remaining, buffer.size).to_i

                image.read_fully(buffer[0, count])
                remaining -= count
            end
        end
    rescue failure
        ISM::Error.propagate(failure)
    end
end
