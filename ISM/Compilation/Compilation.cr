module ISM::Compilation

    alias D = Default

    private def self.check(path)
        text = IO::Memory.new
        status = Process.run(command: D::Inspect, args: ["-Whld", path], env: {"LC_ALL" => "C"}, output: text)
        headers = text.to_s

        unless status.success? && headers.matches?(/Type:\s+DYN/) && headers.includes?("GNU_RELRO") &&
               headers.includes?("BIND_NOW") && headers.matches?(/GNU_STACK.* RW /) && !headers.matches?(/LOAD.* RWE /)
            raise IO::Error.new(D::Invalid)
        end
    rescue failure
        ISM::Error.propagate(failure)
    end

    private def self.compile(source, output, flags, directory)
        arguments = ["build", source] + flags + ["-o", output]
        environment = {"CRYSTAL_CACHE_DIR" => directory}

        unless Process.run(command: D::Compiler, args: arguments, env: environment, output: :inherit, error: :inherit).success?
            raise IO::Error.new("Compilation failed for #{source}")
        end

        check(path: output)
    rescue failure
        ISM::Error.propagate(failure)
    end

    private def self.identity
        digest = Digest::SHA512.new

        digest.update({Crystal::DESCRIPTION, ENV["LIBRARY_PATH"]?, ENV["CRYSTAL_PATH"]?, ENV["CRYSTAL_BUILD_OPTS"]?}.to_json)

        paths = [D::Compiler, "CompileISM.cr"] + Dir.glob("ISM/Compilation/**/*.cr", "ISM/Core/Embedded/**/*.cr",
            "/usr/bin/ld", "/usr/bin/cc", "/usr/lib64/crystal/crystal", "/usr/lib64/crystal/*.a").sort

        ENV.fetch("CRYSTAL_PATH", "lib:/usr/share/crystal/src").split(':').each do |root|
            paths.concat(Dir.glob(File.join(root, "**", "*.cr")).sort)
        end

        paths.each do |path|
            digest.update(path.to_json)

            File.open(filename: path) { |input| digest.update(Digest::SHA512.new.update(input).final) }
        end

        digest.hexfinal
    rescue failure
        ISM::Error.propagate(failure)
    end

    private def self.key(cache)
        path = File.join(ENV["HOME"], D::Key)

        unless File.exists?(path)
            unless Dir.empty?(cache)
                raise IO::Error.new(D::Unsafe)
            end

            File.tempfile(dir: ENV["HOME"]) do |file|
                file.write(Random::Secure.random_bytes(64))
                file.close
                File.link(file.path, path)
            ensure
                File.delete(file.path)
            end
        end

        info = File.info(path: path, follow_symlinks: false)

        unless info.file? && info.owner_id == LibC.getuid.to_s && info.permissions.value == 0o600 && info.size == 64
            raise IO::Error.new(D::Unsafe)
        end

        File.read(filename: path)
    rescue failure
        ISM::Error.propagate(failure)
    end

    private def self.worker(index, name, fingerprint, secret, directory, cache)
        source = "ISM/Core/#{D::Sources[index]}.cr"
        flags = D::Flags + D::Options[index]
        paths = Dir.glob(D::Inputs[index])

        if name == Core::Embedded::Default::Installation
            paths.concat(Dir.glob("CoreLibraries.cr", "ISM/Mirror/catalogue.py", "Exception/**/*.cr", "IO/**/*.cr", "Lib*/**/*.cr"))
        end

        inputs = paths.sort.map { |path| {path, Digest::SHA512.hexdigest(File.read(filename: path))} }
        token = Digest::SHA512.hexdigest({name, source, flags, fingerprint, inputs}.to_json)
        path = File.join(cache, name)
        output = File.join(directory, name)

        if ENV["ISM_CLEAN"]? != "1" && (info = File.info?(path: path, follow_symlinks: false))
            unless info.file? && info.owner_id == LibC.getuid.to_s && info.permissions.value == 0o600 && info.size > 256
                raise IO::Error.new(D::Unsafe)
            end

            record = File.read(filename: path)
            data = record.byte_slice(128)

            unless OpenSSL::HMAC.hexdigest(:sha512, secret, data) == record.byte_slice(0, 128)
                raise IO::Error.new(D::Unsafe)
            end

            if data.starts_with?(token)
                puts "Reusing #{name}"

                return data.byte_slice(128)
            end
        end

        puts "Compiling #{name}"
        compile(source: source, output: output, flags: flags, directory: directory)

        binary = File.read(filename: output)
        data = token + binary
        tag = OpenSSL::HMAC.hexdigest(:sha512, secret, data)

        File.tempfile(dir: cache) do |file|
            file.print(tag, data)
            file.close
            File.rename(old_filename: file.path, new_filename: path)
        end

        binary
    rescue failure
        ISM::Error.propagate(failure)
    end

    def self.build
        cache = File.join(ENV["HOME"], D::Cache)
        directory = File.expand_path(".compile-#{Random::Secure.hex(16)}")

        unless Dir.exists?(cache)
            Dir.mkdir(path: cache, mode: 0o700)
        end

        info = File.info(path: cache, follow_symlinks: false)

        unless info.directory? && info.owner_id == LibC.getuid.to_s && info.permissions.value == 0o700
            raise IO::Error.new(D::Unsafe)
        end

        secret = key(cache: cache)
        fingerprint = identity

        Dir.mkdir(path: directory, mode: 0o700)

        begin
            entries = [] of Tuple(String, Int64, String)
            binaries = [] of String

            Core::Embedded::Default::Names.each_with_index do |name, index|
                bytes = worker(index: index, name: name, fingerprint: fingerprint, secret: secret, directory: directory, cache: cache)

                entries << {name, bytes.bytesize.to_i64, Digest::SHA512.hexdigest(bytes)}
                binaries << bytes
            end

            entry = File.join(directory, "Entry.cr")
            output = File.join(directory, D::Output)

            # The table is compiled into the trusted program. Only the payloads follow the ELF.
            File.write(filename: entry, content: <<-CODE)
                require "../MainLibraries"
                ISM::Core::Embedded.configure(source: ISM::Core::Embedded::Default::Executable, manifest: #{entries.to_json.inspect})
                require "../Main"
                CODE

            puts "Compiling ISM"
            compile(source: entry, output: output, flags: D::Flags, directory: directory)

            File.open(filename: output, mode: "a") do |file|
                binaries.each { |binary| file.write(binary.to_slice) }
            end

            File.rename(old_filename: output, new_filename: D::Output)
        ensure
            FileUtils.rm_rf(directory)
        end
    rescue failure
        ISM::Error.propagate(failure)
    end
end
