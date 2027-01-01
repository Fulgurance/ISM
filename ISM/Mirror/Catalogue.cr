class ISM::Mirror

    alias Limits = StaticArray(Int64, 8)

    record Archive, owner : String, size : Int64, digest : String, limits : Limits?

    record Job, url : String, name : String, authority : String, archive : Archive

    def self.authenticate(pem : String, body : String, signature : String)
        match = Default::PublicKey.match(pem) || raise IO::Error.new(Default::BadSignature)
        der = Base64.decode(match[1])

        unless der.size == 44 && der[0, 12].hexstring == Default::KeyPrefix && signature.bytesize == 64 &&
               Integrity::Signing.valid?(publicKey: der[12, 32], message: body, signature: signature.to_slice.hexstring)
            raise IO::Error.new(Default::BadSignature)
        end
    rescue failure
        ISM::Error.propagate(failure)
    end

    private def self.string(input, pattern)
        length = input.read_bytes(UInt16, IO::ByteFormat::LittleEndian).to_i
        value = input.read_string(length)

        unless value.ascii_only? && pattern.matches?(value)
            raise IO::Error.new(Default::Failed)
        end

        value
    rescue failure
        ISM::Error.propagate(failure)
    end

    def self.catalogue(body, previous, freshness)
        input = IO::Memory.new(body.to_slice)

        unless body.bytesize <= Default::Limit && input.read_string(4) == Default::Magic && input.read_byte == 0
            raise IO::Error.new(Default::Failed)
        end

        dates = Array.new(3) { input.read_bytes(UInt64, IO::ByteFormat::LittleEndian).to_i64 }

        if dates.min.zero? || dates[1] > Time.utc.to_unix + 300 || !(1..Default::Lifetime).includes?(dates[2] - dates[1])
            raise IO::Error.new(Default::DatesError)
        end

        identity = Digest::SHA512.hexdigest(body)
        stamp = "#{dates.first} #{identity}"
        sizes = {} of String => Tuple(Int64, Limits?)
        sources, additions = {1, 2}.map do |section|
            unless input.read_byte == section
                raise IO::Error.new(Default::Mixed)
            end

            count = input.read_bytes(UInt32, IO::ByteFormat::LittleEndian)
            records = {} of String => Archive

            if count > Default::MaxRecords || (section == 1 && count.zero?)
                raise IO::Error.new(Default::Failed)
            end

            count.times do
                name = string(input: input, pattern: Default::FilePattern)
                owner = string(input: input, pattern: Default::Owner)
                size = input.read_bytes(UInt64, IO::ByteFormat::LittleEndian).to_i64
                digest = input.read_string(64).to_slice.hexstring
                archived = name.ends_with?(Default::Xz)

                if records.has_key?(name) || name.ends_with?(".sha512") || name.ends_with?(".sig") || name == Default::Catalogue ||
                   (section == 1 && (!archived || owner == Default::Standalone)) || !size.in?(1..Default::MaxBytes) ||
                   input.read_byte != (archived ? 1 : 0)
                    raise IO::Error.new(Default::Invalid % name)
                end

                limits = if archived
                    values = Limits.new { input.read_bytes(UInt64, IO::ByteFormat::LittleEndian).to_i64 }
                    entries, dirs, total, largest, links, hard, depth, implicit = values

                    unless entries.in?(1..Default::MaxEntries) && depth.in?(1..Default::MaxDepth) && entries + implicit <= Default::MaxEntries &&
                           total <= Default::MaxBytes && largest <= total && dirs + links + hard <= entries && dirs + implicit > 0 &&
                           depth <= entries + implicit && implicit <= entries * depth
                        raise IO::Error.new(Default::Invalid % name)
                    end

                    values
                end

                unless (sizes[digest] ||= {size, limits}) == {size, limits}
                    raise IO::Error.new(Default::Mixed)
                end

                records[name] = Archive.new(owner: owner, size: size, digest: digest, limits: limits)
            end

            records
        end

        if input.pos != input.size
            raise IO::Error.new(Default::Mixed)
        end

        additions.each do |name, entry|
            if (entry.owner != Default::Standalone || sources.has_key?(name)) && sources[name]? != entry
                raise IO::Error.new(Default::Invalid % name)
            end
        end

        if previous && (!Default::Stamp.matches?(previous) || (dates.first <= previous.split.first.to_i64 && stamp != previous))
            raise IO::Error.new(Default::Rollback)
        end

        if Time.utc.to_unix >= dates.last
            unless freshness == Core::Security::Policy::Default::Off
                raise IO::Error.new(Default::Expired)
            end

            puts Default::Warning.colorize(Core::Colour::Default::Amber)
        end

        {stamp, {Default::Main => sources, Default::Extra => additions}}
    rescue failure
        ISM::Error.propagate(failure)
    end
end
