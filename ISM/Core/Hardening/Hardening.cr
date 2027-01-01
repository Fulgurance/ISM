module ISM::Core::Hardening

    alias D = Default
    private record Load, address : Int64, limit : Int64, offset : Int64, length : Int64, flags : Int64

    # Only read bounded ELF64 tables. Never map, load or execute the candidate.
    private def self.readAt(input, offset, length)
        data = Bytes.new(length.to_i)

        unless LibC.pread(input.fd, data, data.size.to_u64, offset.to_i64) == length
            raise IO::Error.new(D::Failure)
        end

        data
    rescue failure
        raise failure
    end

    private def self.number(data, at, width = 8)
        bytes = data[at, width]
        order = IO::ByteFormat::LittleEndian

        case width
        when 2
            order.decode(UInt16, bytes).to_i64
        when 4
            order.decode(UInt32, bytes).to_i64
        else
            order.decode(UInt64, bytes).to_i64
        end
    rescue failure
        raise failure
    end

    private def self.dynamic?(data, protectedStart, protectedEnd)
        immediate = false
        pie = false
        seen = Set(Int64).new

        (data.size // 16).times do |index|
            tag = number(data: data, at: index * 16)
            value = number(data: data, at: index * 16 + 8)

            if tag.zero?
                return immediate && pie
            end

            # Reject RPATH, TEXTREL, RUNPATH and dynamic loader audit overrides.
            case tag
            when 15, 22, 29, 0x6ffffefb, 0x6ffffefc
                return false
            when 3, 24, 30, D::Flags1
                unless seen.add?(tag)
                    return false
                end

                case tag
                when 3
                    unless value >= protectedStart && value + 8 <= protectedEnd
                        return false
                    end
                when 24
                    immediate = true
                when 30
                    if (value & 4) != 0
                        return false
                    end

                    immediate ||= (value & 8) != 0
                when D::Flags1
                    immediate ||= (value & 1) != 0
                    pie = (value & D::Pie) != 0
                end
            end
        end

        false
    rescue failure
        raise failure
    end

    def self.validate(input)
        info = input.info
        size = info.size

        unless info.file? && size.in?(D::Header..D::MaxSize)
            raise IO::Error.new(D::Failure)
        end

        header = readAt(input: input, offset: 0, length: D::Header)
        start = number(data: header, at: 32)
        count = number(data: header, at: 56, width: 2)
        entry = number(data: header, at: 24)

        unless header[0, 7] == D::Prefix.to_slice && number(data: header, at: 16, width: 2) == 3 &&
               number(data: header, at: 18, width: 2) == 62 && number(data: header, at: 20, width: 4) == 1 &&
               number(data: header, at: 52, width: 2) == D::Header && number(data: header, at: 54, width: 2) == D::Entry &&
               count.in?(1..D::MaxHeaders) && start >= D::Header && start + count * D::Entry <= size
            raise IO::Error.new(D::Failure)
        end

        table = readAt(input: input, offset: start, length: count * D::Entry)
        loads = [] of Load
        seen = Set(Int64).new
        first = last = dynamicAddress = dynamicOffset = dynamicLength = 0_i64

        count.to_i.times do |index|
            item = table[index * D::Entry, D::Entry]
            kind = number(data: item, at: 0, width: 4)
            flags = number(data: item, at: 4, width: 4)
            offset = number(data: item, at: 8)
            address = number(data: item, at: 16)
            length = number(data: item, at: 32)
            memory = number(data: item, at: 40)
            limit = address + memory

            if offset + length > size || (kind.in?(2, 3, D::Stack, D::Relro) && !seen.add?(kind))
                raise IO::Error.new(D::Failure)
            end

            case kind
            when 1
                alignment = number(data: item, at: 48)

                if memory < length || (flags & 3) == 3 || address % D::Page != offset % D::Page ||
                   (alignment > 1 && ((alignment & (alignment - 1)) != 0 || address % alignment != offset % alignment)) ||
                   loads.any? { |other| address < other.limit && limit > other.address }
                    raise IO::Error.new(D::Failure)
                end

                loads << Load.new(address: address, limit: limit, offset: offset, length: length, flags: flags)
            when 2
                unless length.in?(16..D::MaxDynamic) && length % 16 == 0 && length <= memory
                    raise IO::Error.new(D::Failure)
                end

                dynamicAddress = address
                dynamicOffset = offset
                dynamicLength = length
            when 3
                unless length.in?(2..256) && D::Interpreters.any? { |path| path.to_slice == readAt(input: input, offset: offset, length: length) }
                    raise IO::Error.new(D::Failure)
                end
            when D::Stack
                unless flags == 6
                    raise IO::Error.new(D::Failure)
                end
            when D::Relro
                first = address
                last = limit - limit % D::Page
            end
        end

        code = loads.any? { |segment| (segment.flags & 1) != 0 && entry >= segment.address && entry < segment.address + segment.length }
        mapped = loads.any? do |segment|
            (segment.flags & 2) != 0 && first >= segment.address && first < segment.limit &&
                dynamicAddress >= first && dynamicAddress + dynamicLength <= last &&
                dynamicAddress - segment.address == dynamicOffset - segment.offset &&
                dynamicOffset + dynamicLength <= segment.offset + segment.length
        end

        unless code && mapped && seen.size == 4 && dynamic?(data: readAt(input: input, offset: dynamicOffset, length: dynamicLength),
                                                           protectedStart: first, protectedEnd: last)
            raise IO::Error.new(D::Failure)
        end
    rescue failure
        raise IO::Error.new(D::Failure, cause: failure)
    end
end
