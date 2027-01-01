require "c/dlfcn"
require "compress/gzip"
require "digest/adler32"
require "../Default/Default"
require "./Native"
require "./Scanner"
require "./Decoder"
require "./Blocks"

module ISM::Core::KernelReader::Runtime

  def self.restrict
    memory = StaticArray[Default::Memory, Default::Memory]
    cpu = StaticArray[Default::Seconds.to_u64, Default::Seconds.to_u64]
    ctx = Native.seccomp_init(0x50001_u32)

    if ctx.null? || Native.setrlimit(9, memory) != 0 || Native.setrlimit(0, cpu) != 0
      raise Default::Failed
    end

    Native.alarm(Default::Seconds)

    Default::Calls.each do |name|
      number = Native.seccomp_syscall_resolve_name(name)

      if number < 0 || Native.seccomp_rule_add(ctx, 0x7fff0000_u32, number, 0) != 0
        raise Default::Failed
      end
    end

    unless Native.seccomp_load(ctx).zero?
      raise Default::Failed
    end
  rescue failure
    raise failure
  end

  def self.configuration(input)
    output = IO::Memory.new

    Compress::Gzip::Reader.open(input) do |reader|
      IO.copy(reader, output, Default::Limit + 1)
    end

    unless output.size.in?(1..Default::Limit)
      raise Default::Invalid
    end

    output.to_slice
  rescue failure
    raise failure
  end

  def self.consume(input, scanner)
    buffer = Bytes.new(Default::Block)

    while (count = input.read(buffer)) > 0
      scanner.accept(chunk: buffer[0, count])
    end
  rescue failure
    raise failure
  end

  def self.image
    header = Bytes.new(Default::Header)
    scanner = Scanner.new

    STDIN.read_fully(header)

    if header[0, 4] == "\x7fELF".to_slice
      scanner.accept(chunk: header)
      consume(input: STDIN, scanner: scanner)
      return scanner.result
    end

    unless header[514, 4] == "HdrS".to_slice
      exit Default::Unsupported
    end

    endian = IO::ByteFormat::LittleEndian
    sectors = header[497].zero? ? 4 : header[497].to_i
    offset = (sectors + 1)*512 + endian.decode(UInt32, header[584, 4]).to_i64
    length = endian.decode(UInt32, header[588, 4]).to_i64

    unless length > 8 && offset + length <= Default::ImageLimit
      raise Default::Invalid
    end

    STDIN.skip(offset - header.size)

    magic = Bytes.new(6)

    STDIN.read_fully(magic)

    kind = case
           when magic[0, 4] == "\x28\xb5\x2f\xfd".to_slice
             :zstd
           when magic == "\xfd7zXZ\x00".to_slice || magic[0, 3] == "\x5d\0\0".to_slice
             :xz
           when magic[0, 4] == "\x02\x21\x4c\x18".to_slice
             :lz4
           when magic == Default::LzoMagic.to_slice[0, 6]
             :lzo
           when magic[0, 3] == "BZh".to_slice
             :bz
           when magic[0, 3] == "\x1f\x8b\x08".to_slice
             :gzip
           when magic[0, 4] == "\x7fELF".to_slice
             :raw
           else
             exit Default::Unsupported
           end
    extra = kind.in?(:gzip, :raw) ? 0 : 4

    STDIN.seek(offset: offset)

    payload = IO::Sized.new(STDIN, read_size: length - extra)

    case kind
    when :raw
      consume(input: payload, scanner: scanner)
    when :gzip
      Compress::Gzip::Reader.open(payload) { |reader| consume(input: reader, scanner: scanner) }
    else
      case kind
      when :lz4
        lz4(input: payload, scanner: scanner)
      when :lzo
        lzo(input: payload, scanner: scanner)
      else
        decode(input: payload, kind: kind, scanner: scanner)
      end

      unless STDIN.read_bytes(UInt32, endian) == scanner.total
        raise Default::Invalid
      end
    end

    unless payload.read_remaining.zero?
      raise Default::Invalid
    end

    scanner.result
  rescue failure
    raise failure
  end
end

begin
  Time.local
  IO::FileDescriptor.set_blocking(STDOUT.fd, true)
  ISM::Core::KernelReader::Runtime.restrict

  result = ARGV.empty? ? ISM::Core::KernelReader::Runtime.image : ISM::Core::KernelReader::Runtime.configuration(input: STDIN)

  unless result
    exit ISM::Core::KernelReader::Default::Missing
  end

  STDOUT.write(result)
rescue failure
  STDERR.puts failure.message
  exit 2
end
