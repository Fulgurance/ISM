module ISM::Integrity::DependencyIntegrity::DmVerity

    def self.prepare(data, size, &)
        salt = Random::Secure.hex(D::ImageSaltBytes)
        arguments = ["format"] + D::ImageParameters + ["--salt=#{salt}", "--hash-offset=#{size}", data, data]
        report = yield arguments
        hash = report.match(D::ReportRoot).try(&.[1])
        reportedSalt = report.match(D::ReportSalt).try(&.[1])
        length = File.size(data)

        unless hash && D::ImageRoot.matches?(hash) && reportedSalt == salt && length == size + DependencyIntegrity.treeSize(bytes: size)
            raise IO::Error.new(D::Invalid % data)
        end

        {length, hash, salt}
    rescue failure
        ISM::Error.propagate(failure)
    end

    def self.verify(path, offset, hash, salt, &)
        # Only signed parameters control verification and the kernel table.
        arguments = ["verify", "--no-superblock"] + D::ImageParameters + ["--salt=#{salt}",
            "--data-blocks=#{offset // D::ImageBlock}", "--hash-offset=#{offset + D::ImageBlock}", path, path, hash]

        yield arguments
    rescue failure
        ISM::Error.propagate(failure)
    end

    def self.mapping(session, device, blocks, hash, salt, &)
        name = D::ImagePrefix + Random::Secure.hex(12)
        table = "0 #{blocks * D::ImageSectors} verity 1 #{device} #{device} #{D::ImageBlock} #{D::ImageBlock} #{blocks} #{blocks + 1} #{D::ImageAlgorithm} #{hash} #{salt}"

        yield(["create", name, "--noudevsync", "--readonly", "--table", table])

        remove = {D::Mapper, ["remove", "--noudevsync", "--deferred", name]}

        session.cleanup << remove

        minor = yield(["info", "-c", "--noheadings", "-o", "minor", name])

        unless D::ImageMinor.matches?(minor)
            raise IO::Error.new(D::Invalid % name)
        end

        {D::ImageDevice + minor, remove}
    rescue failure
        ISM::Error.propagate(failure)
    end
end
