class ISM::Core::KernelReader::Runtime::Scanner

  getter total = 0_i64
  @carry = 0
  @found = false
  @done = false
  @packed = IO::Memory.new
  @buffer = Bytes.new(Default::Block + Default::Start.bytesize)

  private def locate(data, marker, pos = 0)
    ptr = Native.memmem(data.to_unsafe + pos, data.size - pos, marker, marker.size)

    unless ptr.null?
      (ptr - data.to_unsafe).to_i
    end
  rescue failure
    raise failure
  end

  # Preserve marker prefixes across blocks. Scan even after finding the trailer.
  def accept(chunk)
    @total += chunk.size

    if @total > Default::PayloadLimit
      raise Default::Invalid
    end

    @buffer[@carry, chunk.size].copy_from(chunk)
    data = @buffer[0, @carry + chunk.size]
    start = Default::Start.to_slice
    first = locate(data: data, marker: start)

    if first
      if @found || locate(data: data, marker: start, pos: first + 1)
        raise Default::Invalid
      end

      @found = true
    end

    @carry = Math.min(start.size - 1, data.size)

    if @found && !@done
      offset = first ? first + 8 : 0
      last = locate(data: data, marker: Default::Finish.to_slice, pos: offset)
      stop = last || Math.max(first ? offset + 3 : 0, data.size - @carry)

      @packed.write(data[offset, stop - offset])

      if @packed.size > Default::Limit
        raise Default::Invalid
      end

      @done = !!last

      unless last
        @carry = data.size - stop
      end
    end

    @buffer[0, @carry].move_from(data[data.size - @carry, @carry])
  rescue failure
    raise failure
  end

  def result
    unless @found
      return nil
    end

    unless @done
      raise Default::Invalid
    end

    @packed.rewind
    Runtime.configuration(input: @packed)
  rescue failure
    raise failure
  end
end
