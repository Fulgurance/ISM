module ISM::Storage::Recovery

    # A provisioned NV index is dedicated to one active recovery timeline.
    # Never define, reset, or remove hardware state in an installation.
    def self.index
        unless File.info?(path: D::Provision, follow_symlinks: false)
            return nil
        end

        Integrity.recoveryDirectory(path: File.dirname(D::Provision))
        value = Integrity.recoveryRead(path: D::Provision).strip

        unless D::Index.matches?(value)
            raise IO::Error.new(D::Changed)
        end

        value
    rescue failure
        ISM::Error.propagate(failure)
    end

    def self.anchor
        slot = index || raise IO::Error.new(D::Lost)
        metadata = Discovery.run(name: D::Public, args: ["-T", D::Device, slot]).lines.map(&.strip)

        unless metadata.includes?(D::Attributes) && metadata.includes?("friendly: sha256") && metadata.includes?("size: 32")
            raise IO::Error.new(D::Changed)
        end

        bytes = Discovery.run(name: D::Read, args: ["-T", D::Device, "-C", "o", "-s", D::Key.to_s, slot])

        unless bytes.bytesize == D::Key
            raise IO::Error.new(D::Changed)
        end

        bytes.to_slice.hexstring
    rescue failure
        ISM::Error.propagate(failure)
    end

    def self.advance(previous, digest)
        unless previous == anchor
            raise IO::Error.new(D::Changed)
        end

        slot = index || raise IO::Error.new(D::Lost)

        Discovery.run(name: D::Extend, args: ["-T", D::Device, "-C", "o", "-i", "-", slot], input: digest)

        unless expected(previous: previous, digest: digest) == anchor
            raise IO::Error.new(D::Changed)
        end
    rescue failure
        ISM::Error.propagate(failure)
    end

    def self.expected(previous, digest)
        Digest::SHA256.hexdigest(String.new(previous.hexbytes) + digest)
    rescue failure
        ISM::Error.propagate(failure)
    end
end
