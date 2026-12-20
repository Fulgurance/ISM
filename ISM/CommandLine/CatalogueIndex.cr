module ISM
    class CommandLine
        # A damaged or unavailable index costs one eager load. No paths are read from it.
        class CatalogueIndex
            Filename = "Catalogue.index"
            Header = "ISM-CATALOGUE-2"
            Limit = 16 * 1024 * 1024
            @previous = Set(String).new
            @current = Set(String).new
            @path : String
            @directory : String

            getter data : CatalogueData

            def initialize(root : String, writable : Bool)
                @data = CatalogueData.new(root, writable)
                @path = File.join(root, Path::RuntimeDataDirectory, Filename)
                @directory = File.join(root, Path::SoftwaresDirectory)
                read
            end

            private def read
                info = File.info?(@path, follow_symlinks: false)
                return unless info && info.file? && info.size <= Limit && info.owner_id == LibC.geteuid.to_s
                return unless (info.permissions.value & 0o077) == 0
                File.open(@path) do |file|
                    return unless file.info.same_file?(info)
                    return unless file.gets == Header
                    digest = file.gets
                    body = file.gets_to_end
                    return unless Digest::SHA512.hexdigest(body) == digest
                    body.each_line { |line| @previous << line }
                end
            rescue IO::Error
                @previous.clear
            end

            private def identity(path : String)
                return nil unless LibC.lstat(path, out stat) == 0 && (stat.st_mode & LibC::S_IFMT) == LibC::S_IFREG
                "#{stat.st_dev}:#{stat.st_ino}:#{stat.st_size}:#{stat.st_ctim.tv_sec}:#{stat.st_ctim.tv_nsec}"
            end

            def stamp(port : String, name : String, version : String)
                directory = File.join(@directory, port, name, version)
                recipe = identity(File.join(directory, ISM::Filename::Information))
                return nil unless recipe
                installer = File.join(directory, ISM::Filename::Installer)
                code = identity(installer)
                return nil if !code && (File.exists?(installer) || File.symlink?(installer))
                "#{port}/#{name}/#{version}\t#{recipe}\t#{code}"
            end

            def known?(stamp)
                if stamp && @previous.includes?(stamp) && @data.known?(stamp)
                    @current << stamp
                    return true
                end
                false
            end

            def record(stamp)
                @current << stamp if stamp
            end

            def publish
                @data.publish(@current)
                return if @current == @previous || File.symlink?(@path)
                body = @current.join("\n")
                return if body.bytesize + 160 > Limit
                File.tempfile(".catalogue-", ".tmp", dir: File.dirname(@path)) do |file|
                    file.chmod(0o600)
                    file.puts Header
                    file.puts Digest::SHA512.hexdigest(body)
                    file << body
                    file.flush
                    File.rename(file.path, @path)
                ensure
                    File.delete?(file.path)
                end
            rescue IO::Error
                # Read-only catalogues remain usable.
            end
        end
    end
end
