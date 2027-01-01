class ISM::Core::Extraction::Decoder

  getter output = Bytes.new(Default::Block)
  @input = Bytes.new(Default::Block)
  @stream = Native::Stream.new
  @finished = false
  @failed = false
  @hash = Digest::SHA512.new

  def initialize(@file : IO, threads : UInt32, @limit : UInt64)
    options = Native::Options.new(threads: threads, threading: Default::DecoderMemory, limit: Default::DecoderMemory)

    unless threads.in?(1..Default::MaximumThreads) && Native.lzma_stream_decoder_mt(pointerof(@stream), pointerof(options)) == 0
      raise Default::Invalid
    end
  end

  def close
    Native.lzma_end(pointerof(@stream))
  rescue failure
    raise failure
  end

  def read
    if @finished
      return 0_i64
    end

    @stream.output = @output.to_unsafe
    @stream.remaining = @output.size.to_u64

    while @stream.remaining > 0
      if @stream.available.zero?
        count = @file.read(@input)

        if count.zero?
          raise Default::Invalid
        end

        @hash.update(@input[0, count])
        @stream.available = count.to_u64
        @stream.input = @input.to_unsafe
      end

      status = Native.lzma_code(pointerof(@stream), 0)

      if @stream.produced > @limit
        raise Default::Invalid
      end

      if status == 1
        unless @stream.available.zero? && @file.read_byte.nil?
          raise Default::Invalid
        end

        @finished = true
        break
      elsif status != 0
        raise Default::Invalid
      end
    end

    @output.size.to_i64 - @stream.remaining.to_i64
  rescue failure
    raise failure
  end

  # Never unwind a Crystal exception across a C callback.
  def supply(buffer : UInt8**)
    buffer.value = output.to_unsafe
    read
  rescue failure
    @failed = true
    -1_i64
  end

  def finish(checksum)
    while (n = read) > 0
      unless output[0, n].all?(&.zero?)
        raise Default::Invalid
      end
    end

    unless !@failed && @hash.hexfinal == checksum
      raise Default::Invalid
    end
  rescue failure
    raise failure
  end
end
