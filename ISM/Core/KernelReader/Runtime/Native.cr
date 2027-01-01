module ISM::Core::KernelReader::Runtime

  @[Link(ldflags: "-l:libseccomp.so.2 -l:libzstd.so.1 -l:liblzma.so.5 -l:libbz2.so.1")]
  lib Native

    struct Buffer
      ptr : UInt8*
      size : UInt64
      pos : UInt64
    end

    struct Lzma
      input : UInt8*
      available : UInt64
      consumed : UInt64
      output : UInt8*
      remaining : UInt64
      produced : UInt64
      allocator : Void*
      internal : Void*
      reserved : UInt64[9]
    end

    struct Bzip
      input : UInt8*
      available : UInt32
      consumed : UInt32[2]
      output : UInt8*
      remaining : UInt32
      produced : UInt32[2]
      state : Void*
      alloc : Void*
      release : Void*
      opaque : Void*
    end

    fun lzma_auto_decoder(s : Lzma*, limit : UInt64, flags : UInt32) : Int32
    fun lzma_code(s : Lzma*, action : Int32) : Int32
    fun lzma_end(s : Lzma*) : Void
    fun binit = BZ2_bzDecompressInit(s : Bzip*, verbosity : Int32, small : Int32) : Int32
    fun bstep = BZ2_bzDecompress(s : Bzip*) : Int32
    fun bend = BZ2_bzDecompressEnd(s : Bzip*) : Int32
    fun memmem(a : UInt8*, n : LibC::SizeT, b : UInt8*, m : LibC::SizeT) : UInt8*
    fun create = ZSTD_createDStream : Void*
    fun free_stream = ZSTD_freeDStream(x : Void*) : UInt64
    fun step = ZSTD_decompressStream(x : Void*, dst : Buffer*, src : Buffer*) : UInt64
    fun error = ZSTD_isError(r : UInt64) : UInt32
    fun seccomp_init(x : UInt32) : Void*
    fun seccomp_rule_add(ctx : Void*, a : UInt32, sys : Int32, n : UInt32, ...) : Int32
    fun seccomp_load(ctx : Void*) : Int32
    fun seccomp_syscall_resolve_name(s : UInt8*) : Int32
    fun alarm(seconds : UInt32) : UInt32
    fun setrlimit(resource : Int32, values : UInt64*) : Int32
  end
end
