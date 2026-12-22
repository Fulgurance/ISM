module ISM
  class Software
    class Stripping
      module Default
        Tool            = "/usr/bin/strip"
        BatchBytes      =   65536
        BatchCount      =     128
        HeaderSize      =      64
        MaxNames        = 1048576
        Machine         =      62
        Failure         = "Stripping failed for batch beginning with %s"
        Unneeded        = "--strip-unneeded"
        Debug           = "--strip-debug"
        Invalid         = "Invalid STRIPPING declaration"
        Target          = "x86_64"
        TemporaryPrefix = ".ism-strip-"
        Magic           = "\x7fELF\x02\x01\x01"
        Protected       = %w(.note.sig .signature .gnu_debuglink .gnu_debugaltlink .ima .modinfo .gnu.lto_)
        DebugSections   = %w(.debug_ .zdebug_ .stab)
        Environment     = {"LC_ALL" => "C"}
        Tree            = "/**"
        Symbols         = ".symtab"
        Filter          = /\A        \/[a-zA-Z0-9_*+.@?\/-]+\z/
        Field           = /\A    (include|exclude|enabled|mode):(.*)\z/
      end
    end
  end
end
