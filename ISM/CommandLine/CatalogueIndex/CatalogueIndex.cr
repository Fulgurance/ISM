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

                ISM::Error.guard { read }
            end

            private def read
                info = File.info?(@path, follow_symlinks: false)

                unless info && info.file? && info.size <= Limit && info.owner_id == LibC.geteuid.to_s
                    return
                end
                unless (info.permissions.value & 0o077) == 0
                    return
                end
                File.open(@path) do |file|
                    unless file.info.same_file?(info)
                        return
                    end
                    unless file.gets == Header
                        return
                    end

                    digest = file.gets
                    body = file.gets_to_end

                    unless Digest::SHA512.hexdigest(body) == digest
                        return
                    end
                    body.each_line { |line| @previous << line }
                end
            rescue IO::Error
                @previous.clear
            end

            private def identity(path : String)
                unless LibC.lstat(path, out stat) == 0 && (stat.st_mode & LibC::S_IFMT) == LibC::S_IFREG
                    return nil
                end
                "#{stat.st_dev}:#{stat.st_ino}:#{stat.st_size}:#{stat.st_ctim.tv_sec}:#{stat.st_ctim.tv_nsec}"
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            def stamp(port : String, name : String, version : String)
                directory = File.join(@directory, port, name, version)
                history = identity(File.join(File.dirname(directory), Software::Versions::Default::Filename))
                recipe = identity(File.join(directory, ISM::Filename::Information))

                unless recipe && history
                    return nil
                end

                installer = File.join(directory, ISM::Filename::Installer)
                code = identity(installer)

                if !code && (File.exists?(installer) || File.symlink?(installer))
                    return nil
                end
                "#{port}/#{name}/#{version}\t#{recipe}\t#{code}\t#{history}"
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            def known?(stamp)
                if stamp && @previous.includes?(stamp) && @data.known?(stamp)
                    @current << stamp
                    return true
                end
                false
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            def record(stamp)
                if stamp
                    @current << stamp
                end
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            def publish
                @data.publish(@current)
                if @current == @previous || File.symlink?(@path)
                    return
                end

                body = @current.join("\n")

                if body.bytesize + 160 > Limit
                    return
                end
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
