class ISM::Core::Extraction::Writer

  @seen = Set(String).new
  @directories = Set(String).new
  @regular = Set(String).new
  @links = {} of String => String
  @hard = {} of String => String
  @times = [] of Tuple(String, Int64, Int64, UInt32)
  @root = ""
  @actual = StaticArray(Int64, 8).new(0_i64)

  def initialize(@limits : Array(Int64))
  end

  private def opened(path, directory)
    flags = directory ? 0x90000_u64 : 0x800c1_u64
    mode = directory ? 0_u64 : 0o600_u64
    # RESOLVE_BENEATH | RESOLVE_NO_SYMLINKS | RESOLVE_NO_XDEV
    how = StaticArray[flags, mode, 0x0d_u64]
    fd = Native.syscall(437_i64, -100, path.to_unsafe, how.to_unsafe, 24_u64)

    if fd < 0 && Errno.value == Errno::ENOSYS
      # The private root has one writer. Links are deferred until every data file is closed.
      fd = LibC.open(path, flags.to_i | LibC::O_NOFOLLOW, mode.to_u32).to_i64
    end

    if fd < 0
      raise IO::Error.from_errno(Default::Invalid)
    end

    fd.to_i
  rescue failure
    raise failure
  end

  private def stamp(fd, time, ns, mode)
    times = StaticArray(LibC::Timespec, 2).new(LibC::Timespec.new(tv_sec: time, tv_nsec: ns))

    unless LibC.fchmod(fd, mode & Default::Mode) == 0 && LibC.futimens(fd, times) == 0
      raise Default::Invalid
    end
  rescue failure
    raise failure
  end

  private def directory(path)
    if path.empty? || @directories.includes?(path)
      return
    end

    if @directories.size >= @limits[1] + @limits[7] || (@seen.includes?(path) && !@directories.includes?(path))
      raise Default::Invalid
    end

    directory(path: path.rpartition('/')[0])

    if @directories.size >= @limits[1] + @limits[7]
      raise Default::Invalid
    end

    Dir.mkdir(path, 0o700)
    @directories << path
  rescue failure
    raise failure
  end

  private def regular(reader, path, length, time, ns, mode, sparse)
    fd = opened(path: path, directory: false)
    written = 0_i64

    begin
      loop do
        code = Native.archive_read_data_block(reader, out data, out size, out pos)

        if code == 1
          break
        end

        unless code == 0 && (pos == written || (sparse && pos > written)) && pos <= length && size > 0 && size <= length - pos
          raise Default::Invalid
        end

        if pos != written && LibC.lseek(fd, pos, 0) != pos
          raise Default::Invalid
        end

        unless LibC.write(fd, data, size) == size
          raise Default::Invalid
        end

        written = pos + size.to_i64
      end

      unless written == length || (sparse && LibC.ftruncate(fd, length) == 0)
        raise Default::Invalid
      end

      stamp(fd: fd, time: time, ns: ns, mode: mode)
    ensure
      if LibC.close(fd) != 0
        raise Default::Invalid
      end
    end

    @regular << path
  rescue failure
    raise failure
  end

  def entry(reader, item)
    path = String.new(Native.archive_entry_pathname(item)).rstrip('/')
    mode = Native.archive_entry_mode(item)
    kind = mode & Default::Type
    parts = path.split('/')
    size = Native.archive_entry_size(item)
    time = Native.archive_entry_mtime(item)
    ns = Native.archive_entry_mtime_nsec(item)
    hard = Native.archive_entry_hardlink(item)
    link = Native.archive_entry_symlink(item)

    if @root.empty?
      @root = parts.first
    end

    if parts.first != @root || parts.any? { |part| part.empty? || part == "." || part == ".." } ||
       (mode & 0o7000) != 0 || Native.archive_entry_xattr_count(item) != 0 || Native.archive_entry_acl_types(item) != 0 ||
       !Native.archive_entry_fflags_text(item).null? ||
       @seen.includes?(path) || size < 0 || size > @limits[3] || size > @limits[2] - @actual[2] ||
       parts.size > @limits[6] || @seen.size >= @limits[0] || (kind != Default::Directory && @directories.includes?(path))
      raise Default::Invalid
    end

    @actual[0] += 1
    @actual[2] += size
    @actual[3] = Math.max(@actual[3], size)
    @actual[6] = Math.max(@actual[6], parts.size.to_i64)

    directory(path: path.rpartition('/')[0])

    if !hard.null? && link.null? && size.zero? && kind.in?(0, Default::Regular)
      @actual[5] += 1
      @hard[path] = String.new(hard)
    elsif !link.null? && hard.null? && size.zero? && kind == Default::Symbolic
      @actual[4] += 1
      @links[path] = String.new(link)
    elsif link.null? && hard.null? && kind == Default::Directory && size.zero?
      @actual[1] += 1

      directory(path: path)
      @times << {path, time, ns, mode}
    elsif link.null? && hard.null? && kind == Default::Regular
      regular(reader: reader, path: path, length: size, time: time, ns: ns, mode: mode, sparse: Native.archive_entry_sparse_count(item) > 0)
    else
      raise Default::Invalid
    end

    if @actual[1] > @limits[1] || @actual[4] > @limits[4] || @actual[5] > @limits[5]
      raise Default::Invalid
    end

    @seen << path
  rescue failure
    raise failure
  end

  private def checkLink(path, target)
    stack = path.split('/')
    pending = target.split('/').reverse
    hops = 0

    stack.pop

    if target.empty? || target.starts_with?('/')
      raise Default::Invalid
    end

    until pending.empty?
      part = pending.pop

      case part
      when "", "."
        next
      when ".."
        if stack.size <= 1
          raise Default::Invalid
        end

        stack.pop
      else
        stack << part

        if other = @links[stack.join('/')]?
          hops += 1

          if hops > Default::MaximumLinks || other.starts_with?('/')
            raise Default::Invalid
          end

          stack.pop
          pending.concat(other.split('/').reverse)
        end
      end
    end
  rescue failure
    raise failure
  end

  def finish
    @actual[7] = @directories.size - @actual[1]

    unless @actual.to_a == @limits && @directories.includes?(@root)
      raise Default::Invalid
    end

    @hard.each do |path, target|
      unless @regular.includes?(target)
        raise Default::Invalid
      end

      File.link(target, path)
    end

    @links.each do |path, target|
      checkLink(path: path, target: target)
      File.symlink(target, path)
    end

    @times.sort_by! { |row| row[0].count('/') }.reverse_each do |path, time, ns, mode|
      fd = opened(path: path, directory: true)

      begin
        stamp(fd: fd, time: time, ns: ns, mode: mode)
      ensure
        LibC.close(fd)
      end
    end
  rescue failure
    raise failure
  end
end
