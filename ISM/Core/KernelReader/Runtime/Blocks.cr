module ISM::Core::KernelReader::Runtime

  # Linux uses the legacy LZ4 block layout. Only load optional system codecs
  # before the filter is installed. No filenames are taken from the image.
  Lz4 = LibC.dlopen("liblz4.so.1", LibC::RTLD_NOW)
  Lzo = LibC.dlopen("liblzo2.so.2", LibC::RTLD_NOW)

  def self.codec(handle, name)
    if handle.null?
      exit Default::Unsupported
    end

    pointer = LibC.dlsym(handle, name)

    if pointer.null?
      exit Default::Unsupported
    end

    pointer
  rescue failure
    raise failure
  end

  def self.lz4(input, scanner)
    function = codec(handle: Lz4, name: "LZ4_decompress_safe")
    decode = Proc(UInt8*, UInt8*, Int32, Int32, Int32).new(function, Pointer(Void).null)
    source = Bytes.new(Default::Lz4Block + Default::Lz4Block//255 + 16)
    output = Bytes.new(Default::Lz4Block)

    input.skip(4)

    until input.read_remaining.zero?
      size = input.read_bytes(UInt32, IO::ByteFormat::LittleEndian).to_i

      unless size.in?(1..source.size)
        raise Default::Invalid
      end

      input.read_fully(source[0, size])

      count = decode.call(source.to_unsafe, output.to_unsafe, size, output.size)

      unless count.in?(1..output.size)
        raise Default::Invalid
      end

      consume(input: IO::Memory.new(output[0, count]), scanner: scanner)
    end
  rescue failure
    raise failure
  end

  # Accept the kernel lzop profile with a mandatory per-block checksum.
  def self.lzo(input, scanner)
    function = codec(handle: Lzo, name: "lzo1x_decompress_safe")
    decode = Proc(UInt8*, UInt64, UInt8*, UInt64*, Void*, Int32).new(function, Pointer(Void).null)
    endian = IO::ByteFormat::BigEndian
    header = Bytes.new(25 + 255)
    magic = Bytes.new(Default::LzoMagic.bytesize)

    input.read_fully(magic)
    input.read_fully(header[0, 25])

    flags = endian.decode(UInt32, header[8, 4])
    length = 25 + header[24].to_i

    unless magic == Default::LzoMagic.to_slice && endian.decode(UInt16, header[0, 2]) >= 0x0940 && header[6].in?(1..3) &&
           (flags & 0x3fc3) == 1
      raise Default::Invalid
    end

    input.read_fully(header[25, length - 25])

    unless Digest::Adler32.checksum(header[0, length]) == input.read_bytes(UInt32, endian)
      raise Default::Invalid
    end

    source = Bytes.new(Default::LzoBlock)
    output = Bytes.new(Default::LzoBlock)

    loop do
      count = input.read_bytes(UInt32, endian).to_i

      if count.zero?
        break
      end

      size = input.read_bytes(UInt32, endian).to_i
      expected = input.read_bytes(UInt32, endian)

      unless count.in?(1..Default::LzoBlock) && size.in?(1..count)
        raise Default::Invalid
      end

      input.read_fully(source[0, size])

      if count == size
        data = source[0, count]
      else
        actual = count.to_u64

        unless decode.call(source.to_unsafe, size.to_u64, output.to_unsafe, pointerof(actual), Pointer(Void).null).zero? && actual == count
          raise Default::Invalid
        end

        data = output[0, count]
      end

      unless Digest::Adler32.checksum(data) == expected
        raise Default::Invalid
      end

      consume(input: IO::Memory.new(data), scanner: scanner)
    end
  rescue failure
    raise failure
  end
end
