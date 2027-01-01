module ISM::Core::KernelReader::Runtime

  # Native stream structures use the Linux LP64 ABI. Only one decoder is live.
  def self.decode(input, kind, scanner)
    compressed = Bytes.new(Default::Block)
    block = Bytes.new(Default::Block)
    source = Native::Buffer.new
    source.ptr = compressed.to_unsafe
    xz = Native::Lzma.new
    bz = Native::Bzip.new
    ctx = Pointer(Void).null

    case kind
    when :zstd
      ctx = Native.create

      if ctx.null?
        raise Default::Invalid
      end
    when :xz
      unless Native.lzma_auto_decoder(pointerof(xz), Default::PayloadLimit, 0) == 0
        raise Default::Invalid
      end
    when :bz
      unless Native.binit(pointerof(bz), 0, 0) == 0
        raise Default::Invalid
      end
    end

    begin
      loop do
        if source.pos == source.size
          source.size = input.read(compressed).to_u64
          source.pos = 0_u64
        end

        before = source.pos
        available = source.size - before

        case kind
        when :xz
          xz.input = compressed.to_unsafe + before
          xz.available = available
          xz.output = block.to_unsafe
          xz.remaining = block.size.to_u64
          code = Native.lzma_code(pointerof(xz), available.zero? ? 3 : 0)

          unless code.in?(0, 1)
            raise Default::Invalid
          end

          source.pos = source.size - xz.available
          count = block.size - xz.remaining.to_i
          finished = code == 1
        when :bz
          bz.input = compressed.to_unsafe + before
          bz.available = available.to_u32
          bz.output = block.to_unsafe
          bz.remaining = block.size.to_u32
          code = Native.bstep(pointerof(bz))

          unless code.in?(0, 4)
            raise Default::Invalid
          end

          source.pos = source.size - bz.available
          count = block.size - bz.remaining.to_i
          finished = code == 4
        else
          dest = Native::Buffer.new(ptr: block.to_unsafe, size: block.size.to_u64)
          status = Native.step(ctx, pointerof(dest), pointerof(source))

          unless Native.error(status).zero?
            raise Default::Invalid
          end

          count = dest.pos.to_i
          finished = status.zero?
        end

        scanner.accept(chunk: block[0, count])

        if finished
          unless source.pos == source.size && input.read_remaining.zero?
            raise Default::Invalid
          end

          break
        end

        if count.zero? && source.pos == before
          raise Default::Invalid
        end
      end
    ensure
      case kind
      when :xz
        Native.lzma_end(pointerof(xz))
      when :bz
        Native.bend(pointerof(bz))
      else
        Native.free_stream(ctx)
      end
    end
  rescue failure
    raise failure
  end
end
