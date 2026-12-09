module ISM

    module Core

        module Security

            module Default

                CheckWhetherTheUidAndGidBitsAreText = "Check whether the uid and gid bits are set."
                FailedToSetPermissionsOnText = "Failed to set permissions %s on %s"
                FailedToSetTheSystemAccessForText = "Failed to set the system access for /%s"
                CouldNotChangeSystemAccessText = "Could not change system access"
                ExecutionFailureTitle = "Execution failure"
                FunctionExecutionFailure = "Failed to execute the function"

                Id = 250

            end

            # Drops the task to the service account while retaining saved root credentials.
            def self.dropToIsm
                gidResult = LibC.setresgid(realId: Default::Id, effectiveId: Default::Id, savedId: 0)
                if gidResult.negative?
                    raise IO::Error.new(Default::CheckWhetherTheUidAndGidBitsAreText)
                end

                uidResult = LibC.setresuid(realId: Default::Id, effectiveId: Default::Id, savedId: 0)
                if uidResult.negative?
                    raise IO::Error.new(Default::CheckWhetherTheUidAndGidBitsAreText)
                end
            end

            def self.runAsSuperUser(validCondition = true, &)
                # A nested or unelevated command keeps its caller's credentials.
                return yield if !validCondition || LibC.geteuid == 0

                uidResult = LibC.setresuid( realId: 0,
                                            effectiveId: 0,
                                            savedId: Default::Id)
                gidResult = LibC.setresgid( realId: 0,
                                            effectiveId: 0,
                                            savedId: Default::Id)

                if uidResult.negative? || gidResult.negative?
                    ISM::Error.show(className: "ISM::Core::Security",
                                    functionName: "runAsSuperUser",
                                    errorTitle: "Privilege escalation failure",
                                    error: ISM::Core::Security::Default::CheckWhetherTheUidAndGidBitsAreText)
                end

                begin
                    yield
                ensure
                    dropToIsm
                end

                rescue exception
                    ISM::Error.show(className: "ISM::Core::Security",
                                    functionName: "runAsSuperUser",
                                    errorTitle: "Execution failure",
                                    error: "Failed to execute the function",
                                    exception: exception)
            end

            def self.ranAsSuperUser : Bool
                return (LibC.getuid == 0)

                rescue exception
                    ISM::Error.show(className: "ISM::Core::Security",
                                    functionName: "ranAsSuperUser",
                                    errorTitle: "Execution failure",
                                    error: "Failed to execute the function",
                                    exception: exception)
            end

            def self.ranAsMemberOfIsmGroup : Bool
                groupSystemFile = Core::Security.runAsSuperUser {
                    File.read_lines("/etc/group")
                }

                groupSystemFile.each do |line|
                    userName = System::User.find_by(id: LibC.getuid.to_s).username

                    if line.starts_with?(CommandLine::Default::Name) && (line.includes?(userName) || userName == CommandLine::Default::Name)
                        return true
                    end
                end

                return false


                rescue exception
                    ISM::Error.show(className: "ISM::Core::Security",
                                    functionName: "ranAsMemberOfIsmGroup",
                                    errorTitle: "Execution failure",
                                    error: "Failed to execute the function",
                                    exception: exception)
            end

            def self.changeFileMode(path : String, mode : String)
                File.chmod( path: path,
                            permissions: mode.to_i(8))

                rescue exception
                    ISM::Error.show(className: "ISM::Core::Security",
                                    functionName: "changeFileMode",
                                    errorTitle: "Execution failure",
                                    error: (ISM::Core::Security::Default::FailedToSetPermissionsOnText % {mode, path}),
                                    exception: exception)
            end

            def self.changeFileOwner(path : String, user : String, group : String)
                uid = (user.to_i? ? System::User.find_by(id: user).id.to_i : System::User.find_by(name: user).id.to_i)
                gid = (group.to_i? ? System::Group.find_by(id: group).id.to_i : System::Group.find_by(name: group).id.to_i)

                File.chown( path: path,
                            uid: uid,
                            gid: gid)

                rescue exception
                    ISM::Error.show(className: "ISM::Core::Security",
                                    functionName: "changeFileOwner",
                                    errorTitle: "Execution failure",
                                    error: "Failed to change the owner of #{path} to #{user}:#{group}",
                                    exception: exception)
            end

            # Sets the immutable attribute on the system libraries.
            # Example: Locking protects usr/lib64 under the configured root.
            private def self.setLibSystemAccess(commandLine : CommandLine, locked : Bool)
                mode = (locked ? "+" : "-")
                target = "usr/lib64"

                command = "/usr/bin/chattr -R -f #{mode}i #{commandLine.settings.rootPath}#{target}"

                process = commandLine.runSystemCommand(
                    command: command,
                    asRoot: true,
                    viaChroot: false
                )

                if !process.success? && process.exit_code != 1
                    ISM::Error.show(className: "ISM::Core::Security",
                                    functionName: "setLibSystemAccess",
                                    errorTitle: (ISM::Core::Security::Default::FailedToSetTheSystemAccessForText % {target}),
                                    error: ISM::Core::Security::Default::CouldNotChangeSystemAccessText)
                end
            end

            # Sets the immutable attribute on the user commands.
            # Example: Locking protects usr/bin under the configured root.
            private def self.setBinSystemAccess(commandLine : CommandLine, locked : Bool)
                mode = (locked ? "+" : "-")
                target = "usr/bin"

                command = "/usr/bin/chattr -R -f #{mode}i #{commandLine.settings.rootPath}#{target}"

                process = commandLine.runSystemCommand(
                    command: command,
                    asRoot: true,
                    viaChroot: false
                )

                if !process.success? && process.exit_code != 1
                    ISM::Error.show(className: "ISM::Core::Security",
                                    functionName: "setBinSystemAccess",
                                    errorTitle: (ISM::Core::Security::Default::FailedToSetTheSystemAccessForText % {target}),
                                    error: ISM::Core::Security::Default::CouldNotChangeSystemAccessText)
                end
            end

            # Sets the immutable attribute on the system commands.
            # Example: Locking protects usr/sbin under the configured root.
            private def self.setSbinSystemAccess(commandLine : CommandLine, locked : Bool)
                mode = (locked ? "+" : "-")
                target = "usr/sbin"

                command = "/usr/bin/chattr -R -f #{mode}i #{commandLine.settings.rootPath}#{target}"

                process = commandLine.runSystemCommand(
                    command: command,
                    asRoot: true,
                    viaChroot: false
                )

                if !process.success? && process.exit_code != 1
                    ISM::Error.show(className: "ISM::Core::Security",
                                    functionName: "setSbinSystemAccess",
                                    errorTitle: (ISM::Core::Security::Default::FailedToSetTheSystemAccessForText % {target}),
                                    error: ISM::Core::Security::Default::CouldNotChangeSystemAccessText)
                end
            end

            # Sets the immutable attribute on the software helper executables.
            # Example: Locking protects usr/libexec under the configured root.
            private def self.setLibexecSystemAccess(commandLine : CommandLine, locked : Bool)
                mode = (locked ? "+" : "-")
                target = "usr/libexec"

                command = "/usr/bin/chattr -R -f #{mode}i #{commandLine.settings.rootPath}#{target}"

                process = commandLine.runSystemCommand(
                    command: command,
                    asRoot: true,
                    viaChroot: false
                )

                if !process.success? && process.exit_code != 1
                    ISM::Error.show(className: "ISM::Core::Security",
                                    functionName: "setLibexecSystemAccess",
                                    errorTitle: (ISM::Core::Security::Default::FailedToSetTheSystemAccessForText % {target}),
                                    error: ISM::Core::Security::Default::CouldNotChangeSystemAccessText)
                end
            end

            # Applies the requested access state to all protected system directories.
            # Example: Passing locked: false unlocks all four directory trees.
            def self.setSystemAccess(commandLine : CommandLine, locked : Bool)
                setLibSystemAccess(commandLine: commandLine, locked: locked)
                setBinSystemAccess(commandLine: commandLine, locked: locked)
                setSbinSystemAccess(commandLine: commandLine, locked: locked)
                setLibexecSystemAccess(commandLine: commandLine, locked: locked)

                rescue exception
                    ISM::Error.show(className: "ISM::Core::Security",
                                    functionName: "setSystemAccess",
                                    errorTitle: ISM::Core::Security::Default::ExecutionFailureTitle,
                                    error: ISM::Core::Security::Default::FunctionExecutionFailure,
                                    exception: exception)
            end

            # Locks the protected system directories under the configured root.
            # Example: ISM calls this after installing software.
            def self.lockSystemAccess(commandLine : CommandLine)
                setSystemAccess(commandLine: commandLine, locked: true)
                commandLine.systemAccessNeedsRestore = false

                rescue exception
                    ISM::Error.show(className: "ISM::Core::Security",
                                    functionName: "lockSystemAccess",
                                    errorTitle: ISM::Core::Security::Default::ExecutionFailureTitle,
                                    error: ISM::Core::Security::Default::FunctionExecutionFailure,
                                    exception: exception)
            end

            # Unlocks the protected system directories under the configured root.
            # Example: ISM calls this before writing installed software.
            def self.unlockSystemAccess(commandLine : CommandLine)
                commandLine.systemAccessNeedsRestore = true
                setSystemAccess(commandLine: commandLine, locked: false)

                rescue exception
                    ISM::Error.show(className: "ISM::Core::Security",
                                    functionName: "unlockSystemAccess",
                                    errorTitle: ISM::Core::Security::Default::ExecutionFailureTitle,
                                    error: ISM::Core::Security::Default::FunctionExecutionFailure,
                                    exception: exception)
            end

            # Relocks only if this process started temporarily unlocking the system.
            # An explicit security unlock remains in effect until an explicit lock or an installation.
            def self.restoreSystemAccess(commandLine : CommandLine)
                if commandLine.systemAccessNeedsRestore
                    commandLine.systemAccessNeedsRestore = false
                    lockSystemAccess(commandLine: commandLine)
                end
            end

            class Keyring

                module Default

                    ExpectedAPublicKeyDataFileAtText = "Expected a public key INF file at %s"
                    RemotePublicKeyDataSource = "the remote INF"
                    MissingOrInvalidInText = "Missing or invalid %s in %s"
                    ExpectedAnHttpOrHttpsPublicKeyUrlText = "Expected an HTTP or HTTPS public key URL without credentials in %s"
                    PublicKeyDataImportFailedWithHttpText = "Public key INF import failed with HTTP %s."
                    CouldNotFollowThePublicKeyDataRedirectText = "Could not follow the public key INF redirect."
                    AnHttpsPublicKeyImportCannotRedirectToText = "An HTTPS public key import cannot redirect to an insecure URL."
                    ExpectedAnHttpOrHttpsImportUrlWithoutText = "Expected an HTTP or HTTPS import URL without credentials."
                    PublicKeyDataExceedsTheImportSizeLimitText = "Public key INF exceeds the import size limit."
                    PublicKeyIsNotAcceptedReviewAndUseText = "Public key %s is not accepted. Review %s and use %s security keyring add <PublicKey.inf>."

                    PublicKeysSection = "PUBLIC_KEYS"
                    ImportUrlPattern = /\Ahttps?:\/\//i
                    ImportSizeLimit = 64 * 1024
                    ImportRedirectLimit = 5
                    ImportTimeout = 10.seconds

                end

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
                end

                # Opens a port or local public key description and validates its required fields.
                # Example: an empty url is rejected before the record can be accepted.
                def self.readPublicKey(path : String) : ISM::Software::PublicKey
                    information = File.info?(path)

                    if !information || !information.file?
                        raise ArgumentError.new((ISM::Core::Security::Keyring::Default::ExpectedAPublicKeyDataFileAtText % {path.inspect}))
                    end

                    return parsePublicKey(content: File.read(path), source: path)
                end

                # Imports a key description from a local file or an HTTP or HTTPS URL.
                # Example: an HTTPS URL can point to a port's raw PublicKey.inf.
                def self.importPublicKey(source : String) : ISM::Software::PublicKey
                    if !source.matches?(Default::ImportUrlPattern)
                        return readPublicKey(path: source)
                    end

                    content = fetchPublicKeyDescription(uri: URI.parse(source))
                    return parsePublicKey(content: content, source: ISM::Core::Security::Keyring::Default::RemotePublicKeyDataSource)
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
                end

                # Accepts only HTTP and HTTPS import URLs with a host and no credentials.
                # Example: a redirect to file:///tmp/PublicKey.inf is rejected.
                private def self.validateImportUri(uri : URI)
                    if uri.host.to_s.empty? || (uri.scheme != "http" && uri.scheme != "https") || uri.user || uri.password
                        raise ArgumentError.new(ISM::Core::Security::Keyring::Default::ExpectedAnHttpOrHttpsImportUrlWithoutText)
                    end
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
                end

                # Returns the full URL used to identify a keyring entry on the command line.
                # Example: delete uses the same URL displayed by list.
                def self.publicKeyUrl(entry : ISM::Software::PublicKey) : String
                    return entry.url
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
                end

                # Locates the keyring inside the selected system's runtime data directory.
                # Example: the host and a chroot read different keyrings.
                private def directoryPath : String
                    return File.join(@rootPath, Path::KeyringDirectory)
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
                end

            end

        end

    end

end
