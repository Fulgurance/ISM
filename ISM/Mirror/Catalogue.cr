class ISM::Mirror

    record Archive, owner : String, size : Int64, digest : String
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

    private def self.field(lines, prefix, pattern)
        line = lines.next

        unless line.is_a?(String) && line.starts_with?(prefix) && pattern.matches?(value = line.byte_slice(prefix.bytesize))
            raise IO::Error.new(Default::Invalid % prefix)
        end

        value
    rescue failure
        ISM::Error.propagate(failure)
    end

    def self.parseCatalogue(body : String, main : Bool)
        unless body.ascii_only? && body.bytesize <= Default::Limit
            raise IO::Error.new(Default::Failed)
        end

        lines = body.each_line
        records = {} of String => Archive

        unless lines.next == "FORMATVERSION" && lines.next == "    1"
            raise IO::Error.new(Default::Invalid % "FORMATVERSION")
        end

        dates = Default::Dates.map do |label|
            unless lines.next == label
                raise IO::Error.new(Default::Invalid % label)
            end

            field(lines: lines, prefix: "    ", pattern: Default::Number).to_i64
        end

        if dates[1] > Time.utc.to_unix + 300 || !(1..Default::Lifetime).includes?(dates[2] - dates[1])
            raise IO::Error.new(Default::DatesError)
        end

        link = ""

        if main
            unless lines.next == "ADDITIONSSHA512"
                raise IO::Error.new(Default::Mixed)
            end

            link = field(lines: lines, prefix: "    ", pattern: Default::DigestPattern)
        end

        unless lines.next == (main ? "SOURCES" : "ADDITIONS")
            raise IO::Error.new(Default::Failed)
        end

        lines.each do |separator|
            name = field(lines: lines, prefix: "    file: ", pattern: Default::FilePattern)
            owner = field(lines: lines, prefix: "    software: ", pattern: Default::Owner)
            size = field(lines: lines, prefix: "    size: ", pattern: Default::Size).to_i64
            digest = field(lines: lines, prefix: "    sha512: ", pattern: Default::DigestPattern)

            if !separator.empty? || records.has_key?(name) || name.ends_with?(".sha512") || name.ends_with?(".sig") ||
               name.in?("Sources.inf", "Additions.inf") || (main && owner == Default::Standalone)
                raise IO::Error.new(Default::Invalid % name)
            end

            records[name] = Archive.new(owner: owner, size: size, digest: digest)
        end

        {dates, link, records}
    rescue failure
        ISM::Error.propagate(failure)
    end

    def self.pair(first, second, previous, freshness)
        dates, link, sources = parseCatalogue(body: first, main: true)
        other, _, additions = parseCatalogue(body: second, main: false)
        sizes = {} of String => Int64
        identity = Digest::SHA512.hexdigest(first)
        stamp = "#{dates.first} #{identity}"

        unless dates == other && Digest::SHA512.hexdigest(second) == link
            raise IO::Error.new(Default::Mixed)
        end

        {sources, additions}.each do |records|
            records.each_value do |entry|
                unless (sizes[entry.digest] ||= entry.size) == entry.size
                    raise IO::Error.new(Default::Mixed)
                end
            end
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
