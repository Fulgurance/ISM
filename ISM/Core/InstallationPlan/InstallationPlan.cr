class ISM::Core::InstallationPlan

    alias D = Default
    getter data = IO::Memory.new

    def initialize
        @data.write(D::Header.to_slice)
    rescue failure
        ISM::Error.propagate(failure)
    end

    def self.receive(socket : IO)
        size = socket.read_bytes(UInt32, D::Order)

        unless size.in?(D::Header.bytesize..D::Maximum)
            raise IO::Error.new(D::Invalid)
        end

        result = new
        bytes = Bytes.new(size.to_i)

        socket.read_fully(bytes)

        unless bytes[0, D::Header.bytesize] == D::Header.to_slice
            raise IO::Error.new(D::Invalid)
        end

        result.data.write(bytes[D::Header.bytesize..])
        result.data.pos = D::Header.bytesize
        result
    rescue failure
        ISM::Error.propagate(failure)
    end

    def sendTo(socket : IO)
        unless @data.size <= D::Maximum
            raise IO::Error.new(D::Invalid)
        end

        socket.write_bytes(@data.size.to_u32, D::Order)
        socket.write(@data.to_slice)
        socket.flush
    rescue failure
        ISM::Error.propagate(failure)
    end

    def put(value : String)
        if @data.size.to_i64 + value.bytesize + 4 > D::Maximum
            raise IO::Error.new(D::Invalid)
        end

        @data.write_bytes(value.bytesize.to_u32, D::Order)
        @data.write(value.to_slice)
    rescue failure
        ISM::Error.propagate(failure)
    end

    def put(value : Bool)
        @data.write_byte(value ? 1_u8 : 0_u8)
    rescue failure
        ISM::Error.propagate(failure)
    end

    def count(value : Int32)
        unless value.in?(0..D::Entries)
            raise IO::Error.new(D::Invalid)
        end

        @data.write_bytes(value.to_u32, D::Order)
    rescue failure
        ISM::Error.propagate(failure)
    end

    def put(value : Hash(String, String))
        count(value: value.size)

        value.each do |key, item|
            put(value: key)
            put(value: item)
        end
    rescue failure
        ISM::Error.propagate(failure)
    end

    def put(value : Array(String))
        count(value: value.size)
        value.each { |item| put(value: item) }
    rescue failure
        ISM::Error.propagate(failure)
    end

    def count
        size = @data.read_bytes(UInt32, D::Order)

        if size > D::Entries || size > @data.size - @data.pos
            raise IO::Error.new(D::Invalid)
        end

        size.to_i
    rescue failure
        ISM::Error.propagate(failure)
    end

    def text
        length = @data.read_bytes(UInt32, D::Order)

        if length > @data.size - @data.pos
            raise IO::Error.new(D::Invalid)
        end

        value = @data.read_string(length.to_i)

        unless value.valid_encoding? && !value.includes?('\0')
            raise IO::Error.new(D::Invalid)
        end

        value
    rescue failure
        ISM::Error.propagate(failure)
    end

    def flag
        case @data.read_byte
        when 1
            true
        when 0
            false
        else
            raise IO::Error.new(D::Invalid)
        end
    rescue failure
        ISM::Error.propagate(failure)
    end

    def list
        Array(String).new(count) { text }
    rescue failure
        ISM::Error.propagate(failure)
    end

    def mapping
        values = Hash(String, String).new

        count.times do
            key = text

            if values.has_key?(key)
                raise IO::Error.new(D::Invalid)
            end

            values[key] = text
        end

        values
    rescue failure
        ISM::Error.propagate(failure)
    end

    def finish
        unless @data.pos == @data.size
            raise IO::Error.new(D::Invalid)
        end
    rescue failure
        ISM::Error.propagate(failure)
    end
end
