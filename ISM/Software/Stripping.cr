module ISM
  class Software
    # Rules are relative to the target, never the host or the staging prefix.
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

      getter enabled = true
      @option = Default::Unneeded
      @include = [] of String
      @exclude = [] of String

      def initialize(lines : Array(String)?)
        ISM::Error.guard do
            unless lines
              return
            end
            seen = Set(String).new
            group = ""
            invalid = ArgumentError.new(Default::Invalid)

            if lines.empty?
              raise invalid
            end
            lines.each do |line|
              if field = Default::Field.match(line)
                unless seen.add?(field[1])
                  raise invalid
                end
                group = ""

                case field[1]
                when "enabled"
                  unless {" true", " false"}.includes?(field[2])
                    raise invalid
                  end
                  @enabled = field[2] == " true"
                when "mode"
                  unless {" debug", " unneeded"}.includes?(field[2])
                    raise invalid
                  end
                  if field[2] == " debug"
                    @option = Default::Debug
                  end
                else
                  unless field[2].empty?
                    raise invalid
                  end
                  group = field[1]
                end
              elsif line.matches?(Default::Filter) && !group.empty?
                path = line.strip

                if path.split('/').any? { |part| part == ".." || part == "." } || path.includes?("//")
                  raise invalid
                end
                if group == "include"
                  @include << path
                else
                  @exclude << path
                end
              else
                raise invalid
              end
            end
            if (seen.includes?("include") && @include.empty?) || (seen.includes?("exclude") && @exclude.empty?) || (!@enabled && seen.size > 1)
              raise invalid
            end
        end
      end

      private def matches?(pattern, path)
        if pattern.ends_with?(Default::Tree)
          path.starts_with?(pattern[0...-2])
        else
          File.match?(pattern, path)
        end
      rescue ismFailure
        ISM::Error.propagate(ismFailure)
      end

      def selected?(path : String)
        @enabled && !@exclude.any? { |p| matches?(p, path) } &&
          (@include.empty? || @include.any? { |p| matches?(p, path) })
      rescue ismFailure
        ISM::Error.propagate(ismFailure)
      end

      # Limit automatic stripping to ordinary native ELF64 programs and DSOs.
      # Reject overlays (including appended signatures), unknown layouts and
      # extended section indices. Only read the header and section names.
      def eligible?(path : String, verify = false)
        stat = File.info?(path, follow_symlinks: false)

        unless stat && stat.file? && stat.size >= Default::HeaderSize && (stat.permissions.value & 0o6000) == 0
          return false
        end
        unless LibC.lstat(path, out raw) == 0 && raw.st_nlink == 1
          return false
        end
        File.open(path) do |io|
          h = Bytes.new(Default::HeaderSize)
          io.read_fully(h)
          unless h[0, 7] == Default::Magic.to_slice
            return false
          end
          le = IO::ByteFormat::LittleEndian

          unless {2, 3}.includes?(le.decode(UInt16, h[16, 2])) && le.decode(UInt16, h[18, 2]) == Default::Machine
            return false
          end
          offset = le.decode(UInt64, h[40, 8])
          count = le.decode(UInt16, h[60, 2]).to_i
          index = le.decode(UInt16, h[62, 2]).to_i

          unless index > 0 && index < count && le.decode(UInt16, h[58, 2]) == Default::HeaderSize
            return false
          end
          unless offset >= Default::HeaderSize && offset == stat.size - count * Default::HeaderSize
            return false
          end
          io.seek(offset.to_i64 + index * Default::HeaderSize + 24)
          start = io.read_bytes(UInt64, le)
          size = io.read_bytes(UInt64, le)

          unless size.in?(1..Default::MaxNames) && start < offset && size <= offset - start
            return false
          end
          io.seek(start.to_i64)
          names = io.read_string(size.to_i).split('\0')

          if names.any? { |n| Default::Protected.any? { |prefix| n.starts_with?(prefix) } }
            return false
          end
          verify || (@option == Default::Unneeded && names.includes?(Default::Symbols)) ||
            names.any? { |n| Default::DebugSections.any? { |prefix| n.starts_with?(prefix) } }
        end
      rescue ismFailure
        ISM::Error.propagate(ismFailure)
      end

      def run(root : String, files : Array(String), architecture : String)
        unless @enabled && architecture == Default::Target
          return
        end
        batch = [] of String
        bytes = 0

        files.each do |file|
          unless file.starts_with?(root + "/") && selected?(file.lchop(root))
            next
          end
          unless eligible?(file)
            next
          end
          if bytes + file.bytesize > Default::BatchBytes || batch.size >= Default::BatchCount
            process(batch)
            batch.clear
            bytes = 0
          end
          batch << file
          bytes += file.bytesize + 1
        end
        unless batch.empty?
          process(batch)
        end
      rescue ismFailure
        ISM::Error.propagate(ismFailure)
      end

      # Strip private copies first. A rejected batch leaves its inputs intact.
      private def process(files : Array(String))
        copies = [] of String

        begin
          files.each do |path|
            File.tempfile(Default::TemporaryPrefix, dir: File.dirname(path)) do |tmp|
              copies << tmp.path
              File.open(path) { |source| IO.copy(source, tmp) }
            end
          end
          status = Process.run(Default::Tool, [@option, "--"] + copies, env: Default::Environment,
            clear_env: true, error: STDERR)
          unless status.success? && copies.all? { |copy| eligible?(copy, verify: true) }
            raise IO::Error.new(Default::Failure % files.first)
          end
          files.each_with_index do |path, i|
            File.chmod(copies[i], File.info(path).permissions)
            File.rename(copies[i], path)
          end
        ensure
          copies.each { |copy| File.delete?(copy) }
        end
      rescue ismFailure
        ISM::Error.propagate(ismFailure)
      end
    end
  end
end
