class ISM::Core::Elf::Runtime::Reader

    alias D = ISM::Core::Elf::Default

    def initialize(@bytes : Bytes)
        @order = IO::ByteFormat::LittleEndian.as(IO::ByteFormat)
    end

    private def number(at, width)
        data = @bytes[at.to_i, width]

        case width
        when 2
            @order.decode(UInt16, data).to_u64
        when 4
            @order.decode(UInt32, data).to_u64
        else
            @order.decode(UInt64, data)
        end
    rescue failure
        raise failure
    end

    private def string(start, limit)
        data = @bytes[start.to_i, Math.min(limit.to_i - start.to_i, 65536)]
        value = String.new(data[0, data.index(0_u8).not_nil!])

        unless value.valid_encoding? && !value.matches?(/[[:cntrl:]]/)
            raise IO::Error.new(D::Invalid)
        end

        value
    rescue failure
        raise failure
    end

    def cache
        start = 0
        old = @bytes[0, D::Legacy.size] == D::Legacy.to_slice
        legacy = old ? number(12, 4).to_i : 0

        if old
            start = (16 + 12 * legacy + 7) & ~7
        end

        modern = start + D::Current.size <= @bytes.size && @bytes[start, D::Current.size] == D::Current.to_slice
        names = [] of String

        if modern
            count = number(start + 20, 4).to_i
            table = start + 48
            stride = 24
            low = table + stride * count
            high = low + number(start + 24, 4).to_i
            extension = number(start + 32, 4).to_i

            unless @bytes[start + 28].in?(0, 2) && high <= @bytes.size && count <= 200000
                raise IO::Error.new(D::Invalid)
            end

            if extension > 0
                base = extension

                unless base >= high && number(base, 4) == 0xeaa42174
                    raise IO::Error.new(D::Invalid)
                end

                number(base + 4, 4).to_i.times do |i|
                    section = base + 8 + i * 16
                    tag = number(section, 4)
                    offset = number(section + 8, 4).to_i
                    size = number(section + 12, 4).to_i

                    unless offset >= high && offset + size <= @bytes.size
                        raise IO::Error.new(D::Invalid)
                    end

                    if tag == 1
                        unless size % 4 == 0
                            raise IO::Error.new(D::Invalid)
                        end

                        (size // 4).times do |j|
                            pos = start + number(offset + j * 4, 4).to_i

                            if pos < low
                                raise IO::Error.new(D::Invalid)
                            end

                            names << string(start: pos, limit: high)
                        end
                    end
                end
            end
        elsif old
            count = legacy
            table = 16
            stride = 12
            low = table + count * stride
            high = @bytes.size
            start = low

            if low > high || count > 200000
                raise IO::Error.new(D::Invalid)
            end
        else
            raise IO::Error.new(D::Unsupported)
        end

        Array(ISM::Core::Elf::Mapping).new(count) do |i|
            row = table + i * stride
            k = start + number(row + 4, 4).to_i
            v = start + number(row + 8, 4).to_i

            unless k >= low && v >= low
                raise IO::Error.new(D::Invalid)
            end

            key = string(start: k, limit: high)
            path = string(start: v, limit: high)
            capability = modern ? number(row + 16, 8) : 0_u64
            platform = capability.bit(62) == 1 ? names[(capability & 0xffffffff_u64).to_i] : nil

            if key.empty? || key.includes?('/') || !path.starts_with?('/')
                raise IO::Error.new(D::Invalid)
            end

            {name: key, path: path, flags: number(row, 4).to_u32, capability: capability, platform: platform}
        end
    rescue failure
        raise failure
    end

    private def address(pointer, size)
        @loads.each do |region|
            base, offset, length = region

            if pointer >= base && pointer - base + size <= length
                return (offset + pointer - base).to_i
            end
        end

        raise IO::Error.new(D::Invalid)
    rescue failure
        raise failure
    end

    @loads = [] of Tuple(UInt64, UInt64, UInt64)

    private def versions(tags, strings, limit, needs)
        ptr = needs ? 0x6ffffffe : 0x6ffffffc
        requirements = Hash(String, Array(String)).new
        definitions = [] of String
        current = tags.fetch(ptr, 0_u64)
        count = tags.fetch(ptr + 1, 0_u64).to_i
        header = needs ? 16 : 20
        width = needs ? 16 : 8

        unless current.zero? == count.zero? && count <= 65536
            raise IO::Error.new(D::Invalid)
        end

        count.times do |n|
            p = address(pointer: current, size: header)
            total = number(p + (needs ? 2 : 6), 2).to_i
            auxiliary = current + number(p + header - 8, 4)
            name = needs ? string(start: strings + number(p + 4, 4).to_i, limit: limit) : ""

            unless number(p, 2) == 1 && total > 0 && auxiliary >= current + header
                raise IO::Error.new(D::Invalid)
            end

            total.times do |j|
                item = address(pointer: auxiliary, size: width)
                text = string(start: strings + number(item + width - 8, 4).to_i, limit: limit)

                if needs
                    if (number(item + 4, 2) & 2).zero?
                        (requirements[name] ||= [] of String) << text
                    end
                elsif j.zero?
                    definitions << text
                end

                step = number(item + width - 4, 4)

                unless j + 1 == total ? step.zero? : step >= width
                    raise IO::Error.new(D::Invalid)
                end

                auxiliary += step
            end

            advance = number(p + header - 4, 4)

            unless n + 1 == count ? advance.zero? : advance >= header
                raise IO::Error.new(D::Invalid)
            end

            current += advance
        end

        {requirements, definitions}
    rescue failure
        raise failure
    end

    private def notes(start, size)
        cursor = start
        limit = start + size

        while cursor + 12 <= limit
            n = number(cursor, 4).to_i
            length = number(cursor + 4, 4).to_i
            kind = number(cursor + 8, 4)
            desc = cursor + 12 + ((n + 3) & ~3)

            if desc + length > limit
                raise IO::Error.new(D::Invalid)
            end

            if n == 4 && kind == 3 && @bytes[cursor + 12, 4] == "GNU\0".to_slice
                return @bytes[desc, length].hexstring
            end

            cursor = desc + ((length + 3) & ~3)
        end

        nil
    rescue failure
        raise failure
    end

    def inspectBinary(method, library)
        bits = @bytes[4]
        endian = @bytes[5]

        if endian == 2
            @order = IO::ByteFormat::BigEndian
        end

        wide = bits == 2
        width = wide ? 8 : 4
        kind = number(16, 2)
        machine = number(18, 2).to_u16
        table = number(wide ? 32 : 28, width).to_i
        stride = number(wide ? 54 : 42, 2).to_i
        count = number(wide ? 56 : 44, 2).to_i

        unless @bytes[0, 4] == D::Magic && bits.in?(1, 2) && endian.in?(1, 2) && @bytes[6] == 1 &&
               kind.in?(2, 3) && number(20, 4) == 1 && count.in?(1..65534) && stride == (wide ? 56 : 32) &&
               table + stride * count <= @bytes.size
            raise IO::Error.new(D::Invalid)
        end

        handle = Pointer(Void).null

        if method == D::Native
            handle = library.openObject(bytes: @bytes, count: count)
        end

        dynamic = nil
        executable = nil
        relro = false
        interpreter = nil
        buildId = nil
        unsafe = false

        count.times do |index|
            row = table + index * stride
            tag = number(row, 4)
            flags = number(row + (wide ? 4 : 24), 4)
            offset = number(row + width, width)
            virtual = number(row + 2 * width, width)
            size = number(row + 4 * width, width)

            unless handle.null?
                tag, flags, offset, virtual, size = library.segment(handle: handle, index: index)
            end

            if size > 0 && offset + size > @bytes.size
                raise IO::Error.new(D::Invalid)
            end

            case tag
            when 1
                @loads << {virtual, offset, size}
                unsafe ||= flags & 3 == 3
            when 2
                if dynamic || size == 0 || size % (width * 2) != 0
                    raise IO::Error.new(D::Invalid)
                end

                dynamic = {offset.to_i, size.to_i}
            when 3
                interpreter = string(start: offset, limit: offset + size)
            when 4
                buildId ||= notes(start: offset.to_i, size: size.to_i)
            when 0x6474e551
                executable = flags & 1 != 0
            when 0x6474e552
                relro = true
            end
        end

        tags = Hash(Int32, UInt64).new
        names = [] of Int32
        required = [] of String
        definitions = [] of String
        requirements = Hash(String, Array(String)).new
        fields = Hash(Int32, String).new

        if region = dynamic
            terminated = false
            offset, size = region

            (size // (width * 2)).times do |i|
                cursor = offset + i * width * 2
                tag = number(cursor, width)
                value = number(cursor + width, width)

                if tag.zero?
                    terminated = true
                    break
                elsif tag == 1
                    names << value.to_i
                elsif tag.in?(5, 10, 14, 15, 24, 29, 30, 0x6ffffffb, 0x6ffffffc, 0x6ffffffd, 0x6ffffffe, 0x6fffffff)
                    if tags.has_key?(tag.to_i)
                        raise IO::Error.new(D::Invalid)
                    end

                    tags[tag.to_i] = value
                end
            end

            unless terminated
                raise IO::Error.new(D::Invalid)
            end

            if tags.has_key?(5) || tags.has_key?(10) || !names.empty? || tags.keys.any? { |key| key.in?(14,15,29) || key >= 0x6ffffffc }
                length = tags[10].to_i
                strings = address(pointer: tags[5], size: length)
                limit = strings + length

                names.each do |index|
                    required << string(start: strings + index, limit: limit)
                end

                [14, 15, 29].each do |key|
                    if index = tags[key]?
                        fields[key] = string(start: strings + index.to_i, limit: limit)
                    end
                end

                requirements = versions(tags: tags, strings: strings, limit: limit, needs: true).first
                definitions = versions(tags: tags, strings: strings, limit: limit, needs: false).last
            end
        end

        flags1 = tags.fetch(0x6ffffffb, 0_u64)
        pie = kind == 3 && (flags1 & 0x8000000 != 0 || !!interpreter)
        now = tags.has_key?(24) || flags1 & 1 != 0 || tags.fetch(30, 0_u64) & 8 != 0
        security = {pie: kind == 2 ? false : (pie ? true : nil), relro: relro ? (now ? "Full" : "Partial") : "Absent",
                    immediate: dynamic ? now : nil, executableStack: executable, writableExecutable: unsafe, interpreter: interpreter, buildId: buildId}

        {method: method, architecture: {bits, endian, machine}, loadable: kind == 3 && flags1 & 0x8000000 == 0 && !!dynamic,
         needed: required, soname: fields[14]?, rpath: fields[15]?, runpath: fields[29]?, requirements: requirements, definitions: definitions, security: security}
    rescue failure
        raise failure
    end
end
