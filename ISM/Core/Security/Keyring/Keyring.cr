module ISM
    module Core
        module Security
            class Keyring

                # Uses the configured system root for the accepted public key records.
                # Example: a target root gets its own var/ism/keyring directory.
                def initialize(@rootPath : String)
                end

                # Reads the complete INF records accepted on this system.
                # Example: an empty keyring returns an empty array.
                def entries : Array(ISM::Software::PublicKey)
                    path = File.join(directoryPath, Filename::PublicKeys)

                    if !File.exists?(path)
                        return Array(ISM::Software::PublicKey).new
                    end

                    document = Core::Data.parse(content: File.read(path), source: path)
                    section = document.section(name: Default::PublicKeysSection)
                    return section ? document.decode(section, Array(ISM::Software::PublicKey)) : Array(ISM::Software::PublicKey).new
                rescue ismFailure
                    ISM::Error.propagate(ismFailure)
                end

                # Opens a port or local public key description and validates its required fields.
                # Example: an empty url is rejected before the record can be accepted.
                def self.readPublicKey(path : String) : ISM::Software::PublicKey
                    information = File.info?(path)

                    if !information || !information.file?
                        raise ArgumentError.new((ISM::Core::Security::Keyring::Default::ExpectedAPublicKeyDataFileAtText % {path.inspect}))
                    end

                    return parsePublicKey(content: File.read(path), source: path)
                rescue ismFailure
                    ISM::Error.propagate(ismFailure)
                end

                # Imports a key description from a local file or an HTTP or HTTPS URL.
                # Example: an HTTPS URL can point to a port's raw PublicKey.inf.
                def self.importPublicKey(source : String) : ISM::Software::PublicKey
                    if !source.matches?(Default::ImportUrlPattern)
                        return readPublicKey(path: source)
                    end

                    content = fetchPublicKeyDescription(uri: URI.parse(source))
                    return parsePublicKey(content: content, source: ISM::Core::Security::Keyring::Default::RemotePublicKeyDataSource)
                rescue ismFailure
                    ISM::Error.propagate(ismFailure)
                end

                # Parses both local and remote key descriptions with the same checks.
                # Example: a remote record still needs author, email and URL fields.
                private def self.parsePublicKey(content : String, source : String) : ISM::Software::PublicKey
                    entry = ISM::Software::PublicKey.fromData(content, source)

                    {"author" => entry.author, "email" => entry.email, "url" => entry.url}.each do |field, value|
                        if value.strip.empty?
                            raise ArgumentError.new(Default::MissingOrInvalidInText % {field, source})
                        end
                    end

                    url = URI.parse(publicKeyUrl(entry: entry))

                    if !url.host || url.host.to_s.empty? || (url.scheme != "http" && url.scheme != "https") || url.user || url.password
                        raise ArgumentError.new((ISM::Core::Security::Keyring::Default::ExpectedAnHttpOrHttpsPublicKeyUrlText % {source}))
                    end

                    return entry
                rescue ismFailure
                    ISM::Error.propagate(ismFailure)
                end

                # Fetches bounded INF over HTTP or HTTPS and follows redirects.
                # Example: an HTTPS import refuses a redirect that switches to HTTP.
                private def self.fetchPublicKeyDescription(uri : URI) : String
                    redirects = 0

                    loop do
                        validateImportUri(uri: uri)
                        location = nil

                        HTTP::Client.new(uri) do |client|
                            client.connect_timeout = Default::ImportTimeout
                            client.read_timeout = Default::ImportTimeout
                            client.write_timeout = Default::ImportTimeout

                            client.get(uri.request_target) do |response|
                                case response.status
                                when HTTP::Status::OK
                                    return readImportBody(body: response.body_io)
                                when HTTP::Status::MOVED_PERMANENTLY,
                                     HTTP::Status::FOUND,
                                     HTTP::Status::SEE_OTHER,
                                     HTTP::Status::TEMPORARY_REDIRECT,
                                     HTTP::Status::PERMANENT_REDIRECT
                                    location = response.headers["Location"]?
                                else
                                    raise IO::Error.new((ISM::Core::Security::Keyring::Default::PublicKeyDataImportFailedWithHttpText % {response.status_code}))
                                end
                            end
                        end

                        if !location || location.empty? || redirects == Default::ImportRedirectLimit
                            raise IO::Error.new(ISM::Core::Security::Keyring::Default::CouldNotFollowThePublicKeyDataRedirectText)
                        end

                        destination = uri.resolve(location)

                        if uri.scheme == "https" && destination.scheme != "https"
                            raise ArgumentError.new(ISM::Core::Security::Keyring::Default::AnHttpsPublicKeyImportCannotRedirectToText)
                        end

                        uri = destination
                        redirects += 1
                    end
                rescue ismFailure
                    ISM::Error.propagate(ismFailure)
                end

                # Accepts only HTTP and HTTPS import URLs with a host and no credentials.
                # Example: a redirect to file:///tmp/PublicKey.inf is rejected.
                private def self.validateImportUri(uri : URI)
                    if uri.host.to_s.empty? || (uri.scheme != "http" && uri.scheme != "https") || uri.user || uri.password
                        raise ArgumentError.new(ISM::Core::Security::Keyring::Default::ExpectedAnHttpOrHttpsImportUrlWithoutText)
                    end
                rescue ismFailure
                    ISM::Error.propagate(ismFailure)
                end

                # Stops reading remote metadata once it exceeds the allowed size.
                # Example: an oversized response leaves the keyring untouched.
                private def self.readImportBody(body : IO) : String
                    content = IO::Memory.new
                    size = IO.copy(body, content, Default::ImportSizeLimit + 1)

                    if size > Default::ImportSizeLimit
                        raise IO::Error.new(ISM::Core::Security::Keyring::Default::PublicKeyDataExceedsTheImportSizeLimitText)
                    end

                    return content.to_s
                rescue ismFailure
                    ISM::Error.propagate(ismFailure)
                end

                # Returns the full URL used to identify a keyring entry on the command line.
                # Example: delete uses the same URL displayed by list.
                def self.publicKeyUrl(entry : ISM::Software::PublicKey) : String
                    return entry.url
                rescue ismFailure
                    ISM::Error.propagate(ismFailure)
                end

                # Saves newly accepted descriptions in one update.
                # Example: accepting two keys for a port publishes both records together.
                def addEntries(newEntries : Array(ISM::Software::PublicKey)) : Int32
                    lock = lockForUpdate

                    begin
                        accepted = entries
                        previousSize = accepted.size

                        newEntries.each do |entry|
                            if !accepted.includes?(entry)
                                accepted << entry
                            end
                        end

                        added = accepted.size - previousSize

                        if added > 0
                            writeEntries(accepted: accepted)
                        end

                        return added
                    ensure
                        lock.close
                    end
                rescue ismFailure
                    ISM::Error.propagate(ismFailure)
                end

                # Removes one accepted record by its 1-based position in the current list.
                # Example: delete 2 removes only the second entry.
                def deleteEntry(number : Int32) : ISM::Software::PublicKey?
                    lock = lockForUpdate

                    begin
                        accepted = entries

                        if number < 1 || number > accepted.size
                            return nil
                        end

                        removed = accepted.delete_at(number - 1)
                        writeEntries(accepted: accepted)
                        return removed
                    ensure
                        lock.close
                    end
                rescue ismFailure
                    ISM::Error.propagate(ismFailure)
                end

                # Returns the port's download URL only when its entire INF record is accepted.
                # Example: a changed author or URL requires a new approval before downloading.
                def acceptedPublicKeyUrl(path : String) : String
                    entry = self.class.readPublicKey(path: path)
                    url = self.class.publicKeyUrl(entry: entry)

                    if !entries.includes?(entry)
                        command = CommandLine::Default::Name
                        raise ArgumentError.new((ISM::Core::Security::Keyring::Default::PublicKeyIsNotAcceptedReviewAndUseText % {url.inspect, path.inspect, command}))
                    end

                    return url
                rescue ismFailure
                    ISM::Error.propagate(ismFailure)
                end

                # Locates the keyring inside the selected system's runtime data directory.
                # Example: the host and a chroot read different keyrings.
                private def directoryPath : String
                    return File.join(@rootPath, Path::KeyringDirectory)
                rescue ismFailure
                    ISM::Error.propagate(ismFailure)
                end

                # Serializes updates through a separate file whose inode stays the same.
                # Example: two simultaneous add commands each retain the other's entries.
                private def lockForUpdate : File
                    lock = File.open(File.join(directoryPath, ".lock"), "a")

                    begin
                        lock.flock_exclusive
                        return lock
                    rescue exception
                        lock.close
                        raise exception
                    end
                rescue ismFailure
                    ISM::Error.propagate(ismFailure)
                end

                # Publishes a complete INF file after writing the replacement beside it.
                # Example: an interrupted write leaves the previous registry readable.
                private def writeEntries(accepted : Array(ISM::Software::PublicKey))
                    temporary = File.tempfile(".public-keys-", ".inf", dir: directoryPath)

                    begin
                        Core::Data.writeField(temporary, Default::PublicKeysSection, accepted)
                        temporary.close
                        File.rename(temporary.path, File.join(directoryPath, Filename::PublicKeys))
                    ensure
                        temporary.close
                        File.delete?(temporary.path)
                    end
                rescue ismFailure
                    ISM::Error.propagate(ismFailure)
                end

            end
        end
    end
end
