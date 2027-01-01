class ISM::Mirror

    class Interrupted < IO::Error
    end

    class Transfer

        getter active = Set(Process).new
        property cancelled = false

        def stop
            @cancelled = true

            active.to_a.each do |child|
                unless child.terminated?
                    Core::Security.runAsSuperUser(propagate: true) { child.signal(Signal::KILL) }
                end
            end
        rescue failure
            ISM::Error.propagate(failure)
        end

        def fetch(url, limit, target, exact = false, validator : String? = nil, &)
            buffer = Bytes.new(Core::Downloader::Default::Block)

            3.times do |attempt|
                offset = exact ? target.pos : 0_i64

                if cancelled
                    raise IO::Error.new(Default::Failed)
                end

                if exact && offset == limit
                    return
                end

                args = [url, limit.to_s, offset.to_s, exact.to_s]

                if validator
                    args << validator
                end

                child = Core::TaskProgram.withProgram(name: Core::TaskProgram::Default::Downloader) do |program|
                    Core::Security.runAsSuperUser(propagate: true) do
                        ISM::Core::Operation.launch(command: program, args: args, output: Process::Redirect::Pipe, error: Process::Redirect::Pipe, clear_env: true, chdir: "/")
                    end
                end

                active << child

                begin
                    stream = child.output.as(IO::FileDescriptor)
                    stream.read_timeout = 45.seconds
                    marker = stream.read_byte
                    tag = ""

                    if validator && marker == 2
                        tag = stream.gets(210).not_nil!

                        unless tag.empty? || Core::Downloader::Default::Tag.matches?(tag)
                            raise IO::Error.new(Default::Failed)
                        end

                        marker = 0_u8
                    elsif validator && !validator.empty? && marker == 3
                        unless stream.read_byte.nil? && child.wait.success?
                            raise IO::Error.new(Default::Failed)
                        end

                        return nil
                    elsif marker && validator
                        raise IO::Error.new(Default::Failed)
                    end

                    if marker == 0
                        if target.is_a?(File)
                            target.truncate(0)
                        else
                            target.clear
                        end

                        target.rewind
                    elsif marker && (marker != 1 || offset == 0)
                        raise IO::Error.new(Default::Failed)
                    end

                    while (count = stream.read(buffer)) > 0
                        if cancelled || target.pos + count > limit
                            raise IO::Error.new(Default::Failed)
                        end

                        target.write(buffer[0, count])
                        yield target.pos
                    end

                    diagnostic = child.error.gets_to_end
                    status = child.wait

                    if status.success? && marker && (!exact || target.pos == limit)
                        return tag
                    end

                    if !cancelled && status.normal_exit? && status.exit_code == Core::Downloader::Default::Retry && attempt == 2
                        raise Interrupted.new("#{Default::Failed} — #{Core::Display.safe(text: diagnostic.strip)}")
                    end

                    if cancelled || !status.normal_exit? || status.exit_code != Core::Downloader::Default::Retry
                        raise IO::Error.new("#{Default::Failed} — #{Core::Display.safe(text: diagnostic.strip)}")
                    end
                ensure
                    active.delete(child)

                    unless child.terminated?
                        Core::Security.runAsSuperUser(propagate: true) { child.signal(Signal::KILL) }
                        child.wait
                    end

                    child.close
                end

                sleep (1 << attempt).seconds
            end
        rescue failure
            ISM::Error.propagate(failure)
        end

        def read(url, limit)
            result = IO::Memory.new

            fetch(url: url, limit: limit.to_i64, target: result) { }
            result.to_s
        rescue failure
            ISM::Error.propagate(failure)
        end

        def catalogue(base, key, freshness)
            state = File.join(Default::State, Digest::SHA512.hexdigest(key))
            pin = File.join(state, "authority.pem")
            generation = File.join(state, "generation")
            lock = Core::Security.runAsSuperUser(propagate: true) do
                Mirror.directory(path: state)
                Mirror.lock(directory: state)
            end

            begin
                previous, pinned = Core::Security.runAsSuperUser(propagate: true) do
                    {Mirror.present?(path: generation) ? File.read(filename: generation) : nil,
                     Mirror.present?(path: pin) ? File.read(filename: pin) : nil}
                end

                if previous && !pinned
                    raise IO::Error.new(Default::Missing)
                end

                pem = pinned || read(url: key, limit: 16384)
                cache = File.join(state, Default::Catalogue)
                cached = Core::Security.runAsSuperUser(propagate: true) do
                    if previous && Mirror.present?(path: cache) && File.size(cache) <= Default::Limit + 210
                        File.read(filename: cache)
                    end
                end
                tag, _, stored = (cached || "").partition('\n')

                unless Core::Downloader::Default::Tag.matches?(tag) && previous && Digest::SHA512.hexdigest(stored) == previous.split.last
                    tag = ""
                end

                buffer = IO::Memory.new
                response = fetch(url: base + Default::Catalogue, limit: Default::Limit.to_i64, target: buffer, validator: tag) { }
                body = response ? buffer.to_s : stored
                signature = read(url: base + Default::Signature, limit: 64)

                Mirror.authenticate(pem: pem, body: body, signature: signature)

                stamp, records = Mirror.catalogue(body: body, previous: previous, freshness: freshness)

                Core::Security.runAsSuperUser(propagate: true) do
                    unless pinned
                        Mirror.publish(path: pin, contents: pem)
                    end

                    if response && !response.empty? && (previous != stamp || response != tag)
                        Mirror.publish(path: cache, contents: response + "\n" + body)
                    end

                    if previous != stamp
                        Mirror.publish(path: generation, contents: stamp)
                    end
                end

                records
            ensure
                lock.close
            end
        rescue failure
            ISM::Error.propagate(failure)
        end

        def prepare(job, method, &)
            destination = File.join(Default::Cache, job.archive.digest)
            cached = Core::Security.runAsSuperUser(propagate: true) { Mirror.present?(path: destination) }
            path = cached ? destination : Mirror.partial(job: job)

            unless cached
                file = Core::Security.runAsSuperUser(propagate: true) do
                    exists = Mirror.present?(path: path)

                    if !exists || File.size(path) < job.archive.size
                        File.open(filename: path, mode: exists ? "r+" : "w+", perm: 0o600)
                    end
                end

                if file
                    begin
                        file.seek(0, IO::Seek::End)
                        yield file.pos > 0 ? "Resuming" : "Downloading", file.pos
                        fetch(url: job.url, limit: job.archive.size, target: file, exact: true) do |size|
                            yield "Downloading", size
                        end
                        file.flush
                        file.fsync
                    ensure
                        file.close
                    end
                end
            end

            Core::Security.runAsSuperUser(propagate: true) do
                Mirror.verify(job: job, path: path, method: method) do |stage|
                    yield stage, job.archive.size
                end
            end
        rescue failure
            ISM::Error.propagate(failure)
        end
    end
end
