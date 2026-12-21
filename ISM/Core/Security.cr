module ISM

    module Core

        module Security

            module Default

                CheckWhetherTheUidAndGidBitsAreText = "Check whether the uid and gid bits are set."
                FailedToSetPermissionsOnText = "Failed to set permissions %s on %s"
                CouldNotChangeSystemAccessText = "Could not change system access"
                ExecutionFailureTitle = "Execution failure"

                Id = 250
                SetNoNewPrivileges = 38
                ProtectedDirectories = {"usr/lib64", "usr/bin", "usr/sbin", "usr/libexec"}
                AttributeCommand = "/usr/bin/chattr"
                AttributeBatchBytes = 32768
                UnsupportedAttribute = /\Achattr: (?:Operation not supported|Inappropriate ioctl for device|Function not implemented) while (?:reading|setting) flags on (.+)\z/
                ProtectionUnavailable = "Immutable attributes are unavailable for %s."
                ProtectionFailed = "Could not change immutable attributes for %s. %s"
                MissingProtectionTargets = "No eligible system directories were found."
                UnsafeSystemDirectory = "Refusing to follow a symbolic link at %s."

            end

            # Applies to the compiler, its macros and every subsequent installation child.
            # This limits exec transitions. Existing saved IDs are unaffected.
            def self.restrictInstallation
                if LibC.restrictExec(Default::SetNoNewPrivileges, 1, 0, 0, 0).negative?
                    raise RuntimeError.from_errno("Cannot restrict installation children")
                end
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            # Drops the task to the service account while retaining saved root credentials.
            def self.dropToIsm
                if LibC.clearGroups(0, Pointer(LibC::UidT).null).negative?
                    raise RuntimeError.from_errno("Cannot clear supplementary groups")
                end
                gidResult = LibC.setresgid(realId: Default::Id, effectiveId: Default::Id, savedId: 0)

                if gidResult.negative?
                    raise IO::Error.new(Default::CheckWhetherTheUidAndGidBitsAreText)
                end

                uidResult = LibC.setresuid(realId: Default::Id, effectiveId: Default::Id, savedId: 0)

                if uidResult.negative?
                    raise IO::Error.new(Default::CheckWhetherTheUidAndGidBitsAreText)
                end
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            def self.runAsSuperUser(validCondition = true, propagate = false, &)
                # A nested or unelevated command keeps its caller's credentials.
                if !validCondition || LibC.geteuid == 0
                    return yield
                end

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
                    if propagate
                        raise exception
                    end
                    ISM::Error.report(exception)
            end

            def self.ranAsSuperUser : Bool
                return (LibC.getuid == 0)

                rescue exception
                    ISM::Error.report(exception)
            end

            def self.member?(line : String, name : String, primary : String) : Bool
                fields = line.chomp.split(':')

                unless fields.size == 4 && fields[0] == CommandLine::Default::Name && fields[2] == Default::Id.to_s
                    return false
                end
                primary == fields[2] || fields[3].split(',').includes?(name)
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            def self.ranAsMemberOfIsmGroup : Bool
                user = System::User.find_by(id: LibC.getuid.to_s)

                File.each_line("/etc/group") do |line|
                    if member?(line, user.username, LibC.getgid.to_s)
                        return true
                    end
                end
                return false

                rescue exception
                    ISM::Error.report(exception)
            end

            def self.changeFileMode(path : String, mode : String)
                File.chmod( path: path,
                            permissions: mode.to_i(8))

                rescue exception
                    ISM::Error.show(className: "ISM::Core::Security",
                                    functionName: "changeFileMode",
                                    errorTitle: ISM::Error::Default::ExecutionTitle,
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
                                    errorTitle: ISM::Error::Default::ExecutionTitle,
                                    error: "Failed to change the owner of #{path} to #{user}:#{group}",
                                    exception: exception)
            end

            # Use explicit paths because recursive chattr may hide errors from individual files.
            # Example: a symlink in usr/bin must never change an unrelated target.
            private def self.setDirectorySystemAccess(commandLine : CommandLine, directory : String, locked : Bool,
                                                      guard : Software::SecurityMetadata::MountGuard) : Int32
                pending = [directory]
                paths = Array(String).new
                bytes = 0
                changed = 0

                until pending.empty?
                    path = pending.pop

                    if !guard.allowsMetadata?(path: path)
                        next
                    end

                    info = File.info(path, follow_symlinks: false)

                    if info.directory?
                        Dir.each_child(path) do |child|
                            pending << File.join(path, child)
                        end
                    elsif !info.file?
                        next
                    end

                    paths << path
                    bytes += path.bytesize + 1
                    if bytes >= Default::AttributeBatchBytes
                        changed += applyAttributes(commandLine: commandLine, paths: paths, locked: locked)
                        paths.clear
                        bytes = 0
                    end
                end

                if !paths.empty?
                    changed += applyAttributes(commandLine: commandLine, paths: paths, locked: locked)
                end

                return changed
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            # Accept only identified unsupported operations. Permission errors and unknown failures are fatal.
            private def self.applyAttributes(commandLine : CommandLine, paths : Array(String), locked : Bool) : Int32
                diagnostics = IO::Memory.new
                mode = locked ? "+i" : "-i"
                status = commandLine.runSystemCommand(executable: Default::AttributeCommand,
                                                      arguments: [mode] + paths, error: diagnostics)
                if status.success?
                    return paths.size
                end

                detail = diagnostics.to_s.strip

                if status.exit_code? == ExitCode::Chattr::ExecutionFailure && !detail.empty?
                    skipped = Set(String).new

                    detail.each_line do |line|
                        match = Default::UnsupportedAttribute.match(line)

                        if !match || !paths.includes?(match[1]) || !skipped.add?(match[1])
                            raise IO::Error.new(Default::ProtectionFailed % {paths.first, detail})
                        end
                    end

                    return paths.size - skipped.size
                end

                raise IO::Error.new(Default::ProtectionFailed % {paths.first, "#{status} #{detail}"})
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            # Finish the other directories after a failure so that a relock still covers them.
            def self.setSystemAccess(commandLine : CommandLine, locked : Bool, explicitRequest : Bool = false)
                root = File.realpath(commandLine.settings.rootPath)
                guard = Software::SecurityMetadata::MountGuard.new(root: root)
                failures = Array(String).new
                available = 0

                runAsSuperUser do
                    usr = File.join(root, "usr")

                    if File.symlink?(usr)
                        raise IO::Error.new(Default::UnsafeSystemDirectory % usr)
                    end

                    Default::ProtectedDirectories.each do |target|
                        directory = File.join(root, target)

                        begin
                            begin
                                info = File.info(directory, follow_symlinks: false)
                            rescue File::NotFoundError
                                next
                            end

                            if info.symlink?
                                next
                            end

                            if !info.directory? || !guard.allowsMetadata?(path: directory)
                                failures << Default::ProtectionUnavailable % directory
                                next
                            end

                            count = setDirectorySystemAccess(commandLine: commandLine, directory: directory,
                                                             locked: locked, guard: guard)
                            if count.zero?
                                message = Default::ProtectionUnavailable % directory

                                if explicitRequest
                                    failures << message
                                else
                                    Notification.runningSubProcess(message)
                                end
                            end

                            available += count
                        rescue exception
                            failures << "#{directory} #{exception.message}"
                        end
                    end
                end

                if explicitRequest && available.zero? && failures.empty?
                    failures << Default::MissingProtectionTargets
                end

                if !failures.empty?
                    raise IO::Error.new(failures.join("\n"))
                end
            rescue exception
                ISM::Error.show(className: "ISM::Core::Security",
                                functionName: "setSystemAccess",
                                errorTitle: Default::ExecutionFailureTitle,
                                error: Default::CouldNotChangeSystemAccessText,
                                exception: exception,
                                errorCode: ExitCode::SystemAccessFailure)
            end

            # Locks the protected system directories under the configured root.
            # Example: ISM calls this after installing software.
            def self.lockSystemAccess(commandLine : CommandLine)
                setSystemAccess(commandLine: commandLine, locked: true)
                commandLine.systemAccessNeedsRestore = false

                rescue exception
                    ISM::Error.report(exception)
            end

            # Unlocks the protected system directories under the configured root.
            # Example: ISM calls this before writing installed software.
            def self.unlockSystemAccess(commandLine : CommandLine)
                commandLine.systemAccessNeedsRestore = true
                setSystemAccess(commandLine: commandLine, locked: false)

                rescue exception
                    ISM::Error.report(exception)
            end

            # Relocks only if this process started temporarily unlocking the system.
            # An explicit security unlock remains in effect until an explicit lock or an installation.
            def self.restoreSystemAccess(commandLine : CommandLine)
                if commandLine.systemAccessNeedsRestore
                    commandLine.systemAccessNeedsRestore = false
                    lockSystemAccess(commandLine: commandLine)
                end
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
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
