require "digest/sha512"
require "set"

lib WorkspaceSystem
  fun clone = ioctl(fd : Int32, request : UInt64, source : Int32) : Int32
  fun llistxattr(p : UInt8*, b : UInt8*, n : UInt64) : Int64
  fun lgetxattr(p : UInt8*, k : UInt8*, b : UInt8*, n : UInt64) : Int64
end

record Item, path : String, stat : LibC::Stat, link : String?

class HashWork

  @hash = Digest::SHA512.new
  @buf = Bytes.new(65536)
  @names = Bytes.new(65536)

  def put(x : Bytes)
    n = x.size.to_u64
    @hash.update(Bytes.new(pointerof(n).as(UInt8*), 8)).update(x)
  rescue failure
    raise failure
  end

  def field(x : T) forall T
    put(Bytes.new(pointerof(x).as(UInt8*), sizeof(T)))
  rescue failure
    raise failure
  end

  def process(item, dst, archive : CheckpointArchive::Stream? = nil)
    p = item.path
    s = item.stat
    archive.try &.header(item: item)
    @hash.reset
    put(p.to_slice)
    field(s.st_mode)
    field(s.st_uid)
    field(s.st_gid)
    field(s.st_mtim)
    l = WorkspaceSystem.llistxattr(p, @names, @names.size)
    if l < 0
      raise "attributes"
    end
    if l > 0
      String.new(@names[0, l]).split('\0', remove_empty: true).sort.each do |key|
        v = WorkspaceSystem.lgetxattr(p, key, @buf, @buf.size)
        if v < 0
          raise "value"
        end
        put(key.to_slice)
        put(@buf[0, v])
      end
    end
    put(Bytes.empty)
    case s.st_mode & LibC::S_IFMT
    when LibC::S_IFREG
      field(s.st_size)
      field(s.st_nlink)
      if link = item.link
        put(link.to_slice)
      end
      fd = LibC.open(p, LibC::O_RDONLY | LibC::O_NOFOLLOW | LibC::O_CLOEXEC | LibC::O_NONBLOCK)
      if fd < 0
        raise "open"
      end
      begin
        unless LibC.fstat(fd, out t) == 0 && t.st_dev == s.st_dev && t.st_ino == s.st_ino
          raise "stat"
        end
        total = 0_i64
        loop do
          r = LibC.read(fd, @buf, @buf.size)
          if r < 0
            raise "read"
          end
          if r == 0
            break
          end
          block = @buf[0, r]

          @hash.update(block)

          if archive && !item.link
            archive.write(data: block)
          end
          total += r
        end
        unless total == s.st_size
          raise "size"
        end
      ensure
        LibC.close(fd)
      end
    when LibC::S_IFLNK
      l = LibC.readlink(p, @buf, @buf.size)
      unless l >= 0 && l < @buf.size
        raise "symlink"
      end
      put(@buf[0, l])
    when LibC::S_IFDIR
    else
      raise "unexpected type"
    end
    if archive
      archive.finish(item: item)
    end

    @hash.final(dst)
  rescue failure
    raise failure
  end
end

class Walk

  @threads = 1
  @items = [] of Item
  @groups = {} of Tuple(UInt64, UInt64) => Tuple(String, UInt64)
  @count = 0_i64
  @total = 0_i64
  @result = Bytes.new(1024*64)
  @tree = Digest::SHA512.new
  @branch = Digest::SHA512.new
  @branchName = ""
  @source = Digest::SHA512.hexdigest("")
  @serial = HashWork.new
  @counter = Atomic(Int32).new(0)
  @start = Channel(Bool).new
  @done = Channel(Exception?).new

  def initialize(@threads : Int32, @archive : CheckpointArchive::Stream? = nil)
    @threads.times do
      Fiber::ExecutionContext::Isolated.new("hash") do
        work = HashWork.new
        while @start.receive
          begin
            loop do
              k = @counter.add(8)
              if k >= @items.size
                break
              end
              k.upto(Math.min(k + 7, @items.size - 1)) do |j|
                work.process(@items[j], @result[j*64, 64])
              end
            end
            @done.send(nil)
          rescue ex
            @done.send(ex)
          end
        end
      end
    end
  rescue failure
    raise failure
  end

  # Each immediate subtree has its own digest. Bind names through the complete
  # relative paths in the leaves and fold fixed-size branch digests in order.
  def finishBranch
    unless @branchName.empty?
      digest = @branch.final

      if @branchName == "Sources"
        @source = digest.hexstring
      end

      @tree.update(digest)
      @branch.reset
    end
  rescue failure
    raise failure
  end

  def flush
    if archive = @archive
      @items.each_with_index do |item, index|
        @serial.process(item: item, dst: @result[index*64, 64], archive: archive)
      end
    else
      parallelHash
    end

    @items.each_with_index do |item, index|
      name = item.path.byte_slice(2).partition('/')[0]

      if name != @branchName
        finishBranch

        @branchName = name
      end

      @branch.update(@result[index*64, 64])
    end

    @items.clear
  rescue failure
    raise failure
  end

  def parallelHash
    @counter.set(0)
    @threads.times { @start.send(true) }
    @threads.times do
      if ex = @done.receive
        raise ex
      end
    end
  rescue failure
    raise failure
  end

  def visit(dir, device)
    if dir.bytesize > 4096 || dir.count('/') > 256
      raise "depth"
    end
    Dir.children(dir).sort.each do |name|
      p = dir + "/" + name
      unless LibC.lstat(p, out s) == 0
        raise "lstat"
      end
      allowed = @allowed.includes?(p)
      if (s.st_dev != device && !allowed) || (s.st_mode & LibC::S_IFMT == LibC::S_IFLNK && s.st_nlink > 1)
        raise "unexpected mount or link"
      end
      link = nil
      if s.st_mode & LibC::S_IFMT == LibC::S_IFREG
        @count += 1
        @total += s.st_size
        if s.st_nlink > 1
          key = {s.st_dev, s.st_ino}
          first, left = @groups.fetch(key, {p, s.st_nlink})
          if first.starts_with?("./Sources/") != p.starts_with?("./Sources/")
            raise "link crosses source boundary"
          end

          if p != first
            link = first
          end

          @groups[key] = {first, left - 1}
        end
      end
      @items << Item.new(p, s, link)
      if @items.size == 1024
        flush
      end
      if s.st_mode & LibC::S_IFMT == LibC::S_IFDIR
        visit(p, s.st_dev)
      end
    end
  rescue failure
    raise failure
  end

  @allowed : Set(String) = ARGV[1..].to_set
  @device = 0_u64

  def run
    unless LibC.lstat(".", out root) == 0
      raise "root"
    end
    if File.exists?("/proc/self/mountinfo") && File.read_lines("/proc/self/mountinfo").any? { |line| line.split[4].starts_with?("/tree/") }
      raise "unexpected nested mount"
    end
    @device = root.st_dev
    visit(".", @device)
    flush
    unless @groups.values.all? { |v| v.last == 0 }
      raise "outside link"
    end
    @threads.times { @start.send(false) }
    finishBranch

    "#{@tree.final.hexstring} #{@source} #{@count} #{@total}"
  rescue failure
    raise failure
  end
end

@[Link(ldflags: "-l:libarchive.so.13")]
lib LibArchive
  fun archive_entry_new : Void*
  fun archive_entry_free(entry : Void*)
  fun archive_entry_copy_pathname(entry : Void*, path : UInt8*)
  fun archive_read_disk_entry_from_file(reader : Void*, entry : Void*, fd : Int32, stat : LibC::Stat*) : Int32
  fun archive_write_set_options(writer : Void*, options : UInt8*) : Int32
  fun archive_read_disk_new : Void*
  fun archive_read_disk_open(reader : Void*, path : UInt8*) : Int32
  fun archive_read_disk_descend(reader : Void*) : Int32
  fun archive_read_disk_can_descend(reader : Void*) : Int32
  fun archive_read_disk_set_symlink_physical(reader : Void*) : Int32
  fun archive_read_new : Void*
  fun archive_read_support_filter_zstd(reader : Void*) : Int32
  fun archive_read_support_format_tar(reader : Void*) : Int32
  fun archive_read_open_fd(reader : Void*, fd : Int32, size : LibC::SizeT) : Int32
  fun archive_read_next_header(reader : Void*, entry : Void**) : Int32
  fun archive_read_extract(reader : Void*, entry : Void*, flags : Int32) : Int32
  fun archive_read_free(reader : Void*) : Int32
  fun archive_write_disk_new : Void*
  fun archive_write_disk_set_options(writer : Void*, flags : Int32) : Int32
  fun archive_entry_set_pathname(entry : Void*, path : UInt8*)
  fun archive_write_new : Void*
  fun archive_write_set_bytes_in_last_block(writer : Void*, n : Int32) : Int32
  fun archive_write_set_format_pax(writer : Void*) : Int32
  fun archive_write_add_filter_zstd(writer : Void*) : Int32
  fun archive_write_open_fd(writer : Void*, fd : Int32) : Int32
  fun archive_write_header(writer : Void*, entry : Void*) : Int32
  fun archive_write_finish_entry(writer : Void*) : Int32
  fun archive_write_close(writer : Void*) : Int32
  fun archive_write_free(writer : Void*) : Int32
  fun archive_write_data(writer : Void*, data : UInt8*, size : LibC::SizeT) : Int64
  fun archive_entry_pathname(entry : Void*) : UInt8*
  fun archive_entry_set_hardlink(entry : Void*, path : UInt8*)
  fun archive_entry_set_size(entry : Void*, size : Int64)
end

module CheckpointArchive

  alias A = LibArchive

  def self.check(status)
    unless status == 0
      raise IO::Error.new("Checkpoint archive operation failed #{status}")
    end
  rescue failure
    raise failure
  end

  def self.restore
    reader = A.archive_read_new
    if reader.null?
      raise IO::Error.new("Missing archive reader")
    end
    begin
      check(A.archive_read_support_filter_zstd(reader))
      check(A.archive_read_support_format_tar(reader))
      check(A.archive_read_open_fd(reader, 0, 65536))
      while (status = A.archive_read_next_header(reader, out entry)) == 0
        check(A.archive_read_extract(reader, entry, 0x10386))
      end
      check(status - 1)
    ensure
      A.archive_read_free(reader)
    end
  rescue failure
    raise failure
  end

  class Stream

    def initialize(@reader : Void*, @writer : Void*)
    end

    def header(item)
      entry = A.archive_entry_new

      if entry.null?
        raise IO::Error.new("Missing archive entry")
      end

      begin
        stat = item.stat

        A.archive_entry_copy_pathname(entry, item.path)
        CheckpointArchive.check(status: A.archive_read_disk_entry_from_file(@reader, entry, -1, pointerof(stat)))

        if link = item.link
          A.archive_entry_set_hardlink(entry, link)
          A.archive_entry_set_size(entry, 0)
        end

        CheckpointArchive.check(status: A.archive_write_header(@writer, entry))
      ensure
        A.archive_entry_free(entry)
      end
    rescue failure
      raise failure
    end

    def write(data)
      unless A.archive_write_data(@writer, data, data.size) == data.size
        raise IO::Error.new("Incomplete checkpoint")
      end
    rescue failure
      raise failure
    end

    def finish(item)
      original = item.stat

      unless LibC.lstat(item.path, out current) == 0 && original.st_dev == current.st_dev &&
             original.st_ino == current.st_ino && original.st_ctim == current.st_ctim &&
             original.st_mtim == current.st_mtim && original.st_size == current.st_size
        raise IO::Error.new("Workspace changed during checkpoint creation")
      end

      CheckpointArchive.check(status: A.archive_write_finish_entry(@writer))
    rescue failure
      raise failure
    end
  end

  def self.save(expected : String)
    # Libarchive writes directly to the descriptor and cannot retry EAGAIN.
    IO::FileDescriptor.set_blocking(fd: STDOUT.fd, value: true)

    reader = A.archive_read_disk_new
    writer = A.archive_write_new

    begin
      if reader.null? || writer.null?
        raise IO::Error.new("Missing archive writer")
      end

      check(status: A.archive_read_disk_set_symlink_physical(reader))
      check(status: A.archive_write_set_format_pax(writer))
      check(status: A.archive_write_set_options(writer, "hdrcharset=BINARY"))
      check(status: A.archive_write_add_filter_zstd(writer))
      check(status: A.archive_write_set_bytes_in_last_block(writer, 1))
      check(status: A.archive_write_open_fd(writer, 1))

      stream = Stream.new(reader: reader, writer: writer)
      inventory = Walk.new(threads: 0, archive: stream).run

      unless inventory == expected
        raise IO::Error.new("Checkpoint inventory mismatch")
      end

      check(status: A.archive_write_close(writer))
    ensure
      unless reader.null?
        A.archive_read_free(reader)
      end

      unless writer.null?
        A.archive_write_free(writer)
      end
    end
  rescue failure
    raise failure
  end

  def self.copyTree(clone = false)
    reader = A.archive_read_disk_new
    writer = A.archive_write_disk_new
    if reader.null? || writer.null?
      raise IO::Error.new("Missing archive writer")
    end
    begin
      links = {} of Tuple(UInt64, UInt64) => String
      buffer = Bytes.new(65536)
      check(A.archive_read_disk_set_symlink_physical(reader))
      check(A.archive_read_disk_open(reader, "/tree"))

      check(status: A.archive_write_disk_set_options(writer, 0x10386))

      while (status = A.archive_read_next_header(reader, out entry)) == 0
        if A.archive_read_disk_can_descend(reader) == 1
          check(A.archive_read_disk_descend(reader))
        end
        path = String.new(A.archive_entry_pathname(entry))
        if LibC.lstat(path, out st) != 0
          raise IO::Error.new("Missing entry")
        end
        dest = "." + path.lchop("/tree")

        A.archive_entry_set_pathname(entry, dest)
        regular = st.st_mode & LibC::S_IFMT == LibC::S_IFREG
        if regular && st.st_nlink > 1
          key = {st.st_dev, st.st_ino}
          if first = links[key]?
            A.archive_entry_set_hardlink(entry, first)
            A.archive_entry_set_size(entry, 0)
            regular = false
          else
            links[key] = dest
          end
        end
        if clone && regular
          A.archive_entry_set_size(entry, 0)
        end
        check(A.archive_write_header(writer, entry))
        if regular && clone
          File.open(filename: path) do |input|
            File.open(filename: dest, mode: "w") do |target|
              unless WorkspaceSystem.clone(target.fd, 0x40049409_u64, input.fd) == 0
                raise IO::Error.new("Cannot clone file")
              end
            end
          end
        elsif regular
          File.open(filename: path) do |input|
            while (count = input.read(buffer)) > 0
              unless A.archive_write_data(writer, buffer, count) == count
                raise IO::Error.new("Incomplete checkpoint")
              end
            end
          end
        end
        check(A.archive_write_finish_entry(writer))
      end
      check(status - 1)
      check(A.archive_write_close(writer))
    ensure
      A.archive_read_free(reader)
      A.archive_write_free(writer)
    end
  rescue failure
    raise failure
  end
end

case ARGV.first
when "full", "clone"
  CheckpointArchive.copyTree(clone: ARGV.first == "clone")
when "save"
  expected = ARGV.delete_at(1)

  CheckpointArchive.save(expected: expected)
when "restore"
  CheckpointArchive.restore
else
  puts Walk.new(threads: ARGV.first.to_i.clamp(1, 4)).run
end
