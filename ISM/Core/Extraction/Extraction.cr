require "digest/sha512"
require "./Default/Default"
require "./Native"
require "./Decoder"
require "./Writer"

module ISM::Core::Extraction

  def self.restrict(parent, account)
    memory = StaticArray[Default::AddressSpace, Default::AddressSpace]
    none = StaticArray[0_u64, 0_u64]

    Dir.children("/proc/self/fd").each do |name|
      fd = name.to_i

      if fd > 2
        flags = LibC.fcntl(fd, LibC::F_GETFD, 0)

        if flags >= 0 && (flags & LibC::FD_CLOEXEC).zero? && LibC.close(fd) != 0
          raise Default::Restriction
        end
      end
    end

    unless account > 0 && Native.unshare(0x40000000) == 0 && Native.setrlimit(4, none) == 0 &&
           Native.setrlimit(9, memory) == 0 && LibC.chroot(".") == 0 && LibC.chdir("/") == 0 &&
           Native.setgroups(0, nil) == 0 && Native.setresgid(account, account, account) == 0 &&
           Native.setresuid(account, account, account) == 0 && Native.prctl(38, 1, 0, 0, 0) == 0 &&
           Native.prctl(4, 0, 0, 0, 0) == 0 && Native.prctl(1, 9, 0, 0, 0) == 0 && LibC.getppid == parent
      raise Default::Restriction
    end
  rescue failure
    raise failure
  end

  def self.unpack(input, threads, checksum, limits)
    unless limits.size == 8 && Digest::SHA512.new.update(input).hexfinal == checksum
      raise Default::Invalid
    end

    input.rewind

    bound = limits[2] + limits[0] * Default::HeaderAllowance + Default::Trailer
    writer = Writer.new(limits: limits)
    decoder = Decoder.new(file: input, threads: threads, limit: bound.to_u64)
    callback = ->(archive : Void*, context : Void*, ptr : UInt8**) { context.as(Decoder).supply(buffer: ptr) }
    reader = Native.archive_read_new

    begin
      unless !reader.null? && Native.archive_read_support_format_tar(reader) == 0 &&
             Native.archive_read_open(reader, decoder.as(Void*), nil, callback.pointer, nil) == 0
        raise Default::Invalid
      end

      loop do
        code = Native.archive_read_next_header(reader, out item)

        if code == 1
          break
        end

        unless code == 0
          raise Default::Invalid
        end

        writer.entry(reader: reader, item: item)
      end

      decoder.finish(checksum: checksum)
    ensure
      status = Native.archive_read_free(reader)

      decoder.close

      unless status == 0
        raise Default::Invalid
      end
    end

    writer.finish
  rescue failure
    raise failure
  end
end

begin
  if ISM::Core::Extraction::Native.setlocale(0, "C.UTF-8").null?
    raise ISM::Core::Extraction::Default::Restriction
  end

  ISM::Core::Extraction.restrict(parent: ARGV[0].to_i, account: ARGV[1].to_u32)
  ISM::Core::Extraction.unpack(input: STDIN, threads: ARGV[2].to_u32, checksum: ARGV[3], limits: ARGV[4].split(',').map(&.to_i64))
rescue failure
  STDERR.puts(ISM::Core::Extraction::Default::Invalid)
  exit 1
end
