module ISM::Core::Extraction

  @[Link(ldflags: "-l:libarchive.so.13 -l:liblzma.so.5")]
  lib Native

    # Linux LP64, liblzma 5.x ABI. All reserved fields are zero.
    struct Stream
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

    struct Options
      flags : UInt32
      threads : UInt32
      block : UInt64
      timeout : UInt32
      preset : UInt32
      filters : Void*
      check : UInt32
      reserved : UInt32[7]
      threading : UInt64
      limit : UInt64
      padding : UInt64[6]
    end

    fun lzma_stream_decoder_mt(stream : Stream*, options : Options*) : Int32
    fun lzma_code(stream : Stream*, action : Int32) : Int32
    fun lzma_end(stream : Stream*)
    fun archive_read_new : Void*
    fun archive_read_support_format_tar(reader : Void*) : Int32
    fun archive_read_open(reader : Void*, context : Void*, op : Void*, read : Void*, close : Void*) : Int32
    fun archive_read_next_header(reader : Void*, entry : Void**) : Int32
    fun archive_read_data_block(reader : Void*, data : Void**, size : UInt64*, offset : Int64*) : Int32
    fun archive_read_free(reader : Void*) : Int32
    fun archive_entry_pathname(entry : Void*) : UInt8*
    fun archive_entry_mode(entry : Void*) : UInt32
    fun archive_entry_size(entry : Void*) : Int64
    fun archive_entry_mtime(entry : Void*) : Int64
    fun archive_entry_mtime_nsec(entry : Void*) : Int64
    fun archive_entry_hardlink(entry : Void*) : UInt8*
    fun archive_entry_symlink(entry : Void*) : UInt8*
    fun archive_entry_xattr_count(entry : Void*) : Int32
    fun archive_entry_acl_types(entry : Void*) : Int32
    fun archive_entry_sparse_count(entry : Void*) : Int32
    fun archive_entry_fflags_text(entry : Void*) : UInt8*
    fun setlocale(category : Int32, name : UInt8*) : UInt8*
    fun syscall(number : Int64, ...) : Int64
    fun prctl(option : Int32, ...) : Int32
    fun setgroups(count : UInt64, ids : UInt32*) : Int32
    fun setresuid(a : UInt32, b : UInt32, c : UInt32) : Int32
    fun setresgid(a : UInt32, b : UInt32, c : UInt32) : Int32
    fun unshare(flags : Int32) : Int32
    fun setrlimit(resource : Int32, values : UInt64*) : Int32
  end
end
