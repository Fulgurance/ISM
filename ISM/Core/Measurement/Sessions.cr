module ISM::Core::Measurement

    alias Session = NamedTuple(id: String, software: String, installer: String, architecture: String,
                               mode: String, pass: String, options: Array(String), backend: String,
                               time: Int64, expected: Int64, completed: Int64, state: String, chain: String)
    @@session : Session?
    @@rows = [] of Evidence

    def self.beginSession(info, digest, backend, mode, expected)
        id = Random::Secure.hex(12)
        pass = info.getEnabledPass
        options = info.options.select(&.active).map(&.name).sort
        data = {id: id, software: info.fullVersionName, installer: digest, architecture: CallFilter::Default::Architecture,
                mode: mode, pass: pass.empty? ? "Normal" : pass, options: options, backend: backend,
                time: Time.utc.to_unix_ms, expected: expected.to_i64, completed: 0_i64, state: D::Incomplete, chain: ""}

        @@rows.clear
        @@session = data

        persist(data: data)
        id
    rescue failure
        ISM::Error.propagate(failure)
    end

    private def self.persist(data, payload : String? = nil)
        Security.runAsSuperUser(propagate: true) do
            directory = File.join(D::Directory, data[:id])

            [D::Directory, directory].each do |path|
                unless File.info?(path: path, follow_symlinks: false)
                    Dir.mkdir(path: path, mode: 0o700)
                end

                check(path: path, directory: true)
            end

            if payload
                File.write(filename: File.join(directory, data[:completed].to_s + D::Extension), content: payload, perm: 0o600)
            end

            message = data.to_json
            signature = Integrity::Signing.sign(seed: identity(create: true), message: D::SessionDomain + message)
            temporary = File.join(directory, Random::Secure.hex(16))

            File.write(temporary, signature + "\n" + message, perm: 0o600)
            File.rename(old_filename: temporary, new_filename: File.join(directory, D::Manifest))
        end
    rescue failure
        ISM::Error.propagate(failure)
    end

    def self.completeBuild
        if data = @@session
            if data[:mode] == D::Installation && @@rows.none? { |row| CallFilter::Default::Phases.includes?(row[:command].partition('/').first) }
                finishSession(success: false)
                return
            end

            unless @@rows.any? { |row| CallFilter::Default::Phases.includes?(row[:command].partition('/').first) }
                raise IO::Error.new(D::Failed)
            end

            payload = @@rows.to_json
            chain = Digest::SHA512.hexdigest(data[:chain] + payload)
            updated = data.merge(completed: data[:completed] + 1, chain: chain)

            persist(data: updated, payload: payload)
            @@session = updated
            @@rows.clear
        end
    rescue failure
        ISM::Error.propagate(failure)
    end

    def self.finishSession(success)
        if data = @@session
            complete = success && data[:completed] == data[:expected] && @@rows.empty?

            persist(data: data.merge(state: complete ? D::Complete : D::FailedState))

            if success && !complete
                raise IO::Error.new(D::Failed)
            end
        end
    rescue failure
        ISM::Error.propagate(failure)
    ensure
        @@session = nil
        @@rows.clear
    end

    def self.history
        result = [] of Session

        Security.runAsSuperUser(propagate: true) do
            if Dir.exists?(D::Directory)
                check(path: D::Directory, directory: true)
                publicKey = Integrity::Signing.publicKey(seed: identity(create: false))

                Dir.children(D::Directory).each do |id|
                    unless D::SessionId.matches?(id)
                        next
                    end

                    directory = File.join(D::Directory, id)
                    path = File.join(directory, D::Manifest)

                    check(path: directory, directory: true)

                    unless File.exists?(path)
                        next
                    end

                    signature, _, message = PatchInformation.readRegular(path: path).partition('\n')

                    unless Integrity::Signing.valid?(publicKey: publicKey, message: D::SessionDomain + message, signature: signature)
                        raise IO::Error.new(D::Invalid)
                    end

                    data = Session.from_json(message)

                    unless data[:id] == id
                        raise IO::Error.new(D::Invalid)
                    end

                    result << data
                end
            end
        end

        result.sort_by!(&.[:time]).reverse!
    rescue failure
        ISM::Error.propagate(failure)
    end

    def self.evidence(data : Session)
        unless data[:state] == D::Complete && data[:expected] == data[:completed] && data[:expected] > 0 && data[:mode] != D::Test
            raise ArgumentError.new(D::Invalid)
        end

        rows = [] of Evidence
        chain = ""

        Security.runAsSuperUser(propagate: true) do
            directory = File.join(D::Directory, data[:id])

            check(path: directory, directory: true)

            1_i64.upto(data[:completed]) do |number|
                path = File.join(directory, number.to_s + D::Extension)

                check(path: path, directory: false)

                payload = File.read(filename: path)
                chain = Digest::SHA512.hexdigest(chain + payload)
                batch = Array(Evidence).from_json(payload)
                contexts = batch.map { |row| {row[:options], row[:environment]} }.uniq

                unless contexts.size == 1 && batch.all? { |row| row[:software] == data[:software] && row[:installer] == data[:installer] && row[:architecture] == data[:architecture] && row[:pass] == data[:pass] && row[:backend] == data[:backend] }
                    raise IO::Error.new(D::Invalid)
                end

                rows.concat(batch)
            end
        end

        unless chain == data[:chain]
            raise IO::Error.new(D::Invalid)
        end

        rows
    rescue failure
        ISM::Error.propagate(failure)
    end

end
