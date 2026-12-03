module ISM

    class Port

        include JSON::Serializable

        module Default

            PortNamePattern = /\A[A-Za-z0-9][A-Za-z0-9._-]*\z/
            OpeningDirectoryPrefix = ".ism-opening-"
            GitUrlCredentialsPattern = /([A-Za-z][A-Za-z0-9+.-]*:\/\/)[^\s\/'"@]+@/
            GitUrlQueryPattern = /([A-Za-z][A-Za-z0-9+.-]*:\/\/[^\s'"?]+)\?[^\s'"]+/
            GitControlCharacterPattern = /[\x00-\x08\x0B-\x1F\x7F]/

            InvalidPortNameText = "Invalid port name %s."
            PublicKeyDeclined = "A public key was declined."
            PortOpeningRaceMessage = "A port registration or checkout was created while this port was opening."
            FailedToOpenPortReasonText = "Failed to open port @%s. Reason: %s"
            CouldNotCloneMasterText = "could not clone master"
            CouldNotVerifyTheClonedMasterBranchText = "could not verify the cloned master branch"
            MissingClonedMasterBranchMessage = "The cloned port does not have a checked-out master branch."
            CheckoutExistsWithoutAPortRegistrationAtText = "Checkout %s exists without a port registration at %s."
            InvalidRegistrationFileMessage = "The port registration at %s is not a regular file."
            RegistrationNameMismatchMessage = "The name in the registration at %s does not match the requested port."
            RegistrationUrlConflictMessage = "The port name is already registered for a different URL at %s."
            MissingRegisteredCheckoutMessage = "The port is registered, but there is no usable Git checkout at %s."
            ExpectedARegularPublicKeyFileAtText = "Expected a regular public key file at %s"
            CouldNotFetchMasterText = "could not fetch master"
            CouldNotResolveTheFetchedCommitText = "could not resolve the fetched commit"
            CouldNotInitializeTheGitCheckoutText = "could not initialize the Git checkout"
            CouldNotInspectTheWorkingTreeText = "could not inspect the working tree"
            CouldNotCheckOutTheFetchedCommitBecauseText = "Could not check out the fetched commit because the staging checkout contains local changes."
            CouldNotCheckOutTheFetchedCommitText = "could not check out the fetched commit"
            GitFailureDetails = "Git %s. %s"
            GitExitedWithStatusText = "Git exited with status %s."

            enum OpenResult

                Opened
                AlreadyOpen
                Failed

            end

        end

        property name : String
        property url : String

        def initialize( @name = String.new,
                        @url = String.new)
        end

        def self.filePathPrefix : String
            return Ism.settings.rootPath+Path::PortsDirectory
        end

        def self.directoryPathPrefix : String
            return Ism.settings.rootPath+Path::SoftwaresDirectory
        end

        def self.exists(name : String) : Bool
            Dir.glob("#{self.filePathPrefix}/*").each do |port|
                filename = port.sub(self.filePathPrefix,"")[0..-6]

                if filename.downcase == name.downcase || "@#{filename.downcase}" == name.downcase
                    return true
                end
            end

            return false

            rescue exception
                ISM::Error.show(className: "ISM::Port",
                                functionName: "exists",
                                errorTitle: "Execution failure",
                                error: "Failed to execute the function",
                                exception: exception)
        end

        def self.delete(name : String)
            Dir.glob("#{self.filePathPrefix}/*").each do |port|
                filename = port.sub(self.filePathPrefix,"")[0..-6]

                if filename.downcase == name.downcase || "@#{filename.downcase}" == name.downcase
                    File.delete(self.filePathPrefix+filename+".json")
                    FileUtils.rm_r(self.directoryPathPrefix+filename)
                    break
                end
            end

            rescue exception
                ISM::Error.show(className: "ISM::Port",
                                functionName: "delete",
                                errorTitle: "Execution failure",
                                error: "Failed to execute the function",
                                exception: exception)
        end

        def self.filePath(name : String) : String
            return filePathPrefix+name+".json"
        end

        def self.directoryPath(name : String) : String
            return directoryPathPrefix+name
        end

        def self.loadConfiguration(path = filePath)
            return from_json(File.read(path))

            rescue exception
                ISM::Error.show(className: "ISM::Port",
                                functionName: "loadConfiguration",
                                errorTitle: "Execution failure",
                                error: "Failed to execute the function",
                                exception: exception)
        end

        def self.softwareNumber(name : String) : Int32
            return Dir.glob("#{self.directoryPath(name)}/*").size

            rescue exception
                ISM::Error.show(className: "ISM::Port",
                                functionName: "softwareNumber",
                                errorTitle: "Execution failure",
                                error: "Failed to execute the function",
                                exception: exception)
        end

        def filePath : String
            return self.class.filePathPrefix+@name+".json"
        end

        def directoryPath : String
            return self.class.directoryPathPrefix+@name
        end

        def softwareNumber
            return self.class.softwareNumber(@name)
        end

        def writeConfiguration
            file = File.open(filePath,"w")
            to_json(file)
            file.close

            rescue exception
                ISM::Error.show(className: "ISM::Port",
                                functionName: "writeConfiguration",
                                errorTitle: "Execution failure",
                                error: "Failed to execute the function",
                                exception: exception)
        end

        def isAvailable : Bool
            process = Process.new(  "git ls-remote",
                                    shell: true,
                                    chdir: directoryPath)
            result = process.wait

            return result.success?

            rescue exception
                ISM::Error.show(className: "ISM::Port",
                                functionName: "isAvailable",
                                errorTitle: "Execution failure",
                                error: "Failed to execute the function",
                                exception: exception)
        end

        def setup
            Dir.mkdir_p(directoryPath)

            Process.run("git init",
                        shell: true,
                        chdir: directoryPath)

            Process.run("git remote add origin #{@url}",
                        shell: true,
                        chdir: directoryPath)
        end

        # Fetches a new port into a staging directory and asks about its unfamiliar keys.
        # Example: declining a key leaves the port unregistered and the keyring untouched.
        def open : Default::OpenResult
            if !@name.matches?(Default::PortNamePattern)
                raise ArgumentError.new((ISM::Port::Default::InvalidPortNameText % {@name.to_json}))
            end

            existing = checkExistingOpen

            if existing
                return existing
            end

            parent = File.dirname(directoryPath)
            staging = File.join(parent, "#{Default::OpeningDirectoryPrefix}#{Random::Secure.hex(12)}")
            Dir.mkdir(staging, 0o700)

            begin
                checkoutPath = File.join(staging, "checkout")

                cloneOpeningCheckout(staging: staging, checkoutPath: checkoutPath)

                keyring = Core::Security::Keyring.new(rootPath: Ism.settings.rootPath)
                newEntries = approvePublicKeys(checkoutPath: checkoutPath, keyring: keyring)

                if !newEntries
                    raise ArgumentError.new(ISM::Port::Default::PublicKeyDeclined)
                end

                if !publishOpenedPort(staging: staging, checkoutPath: checkoutPath, keyring: keyring, newEntries: newEntries)
                    existing = checkExistingOpen

                    if existing
                        return existing
                    end

                    raise IO::Error.new(ISM::Port::Default::PortOpeningRaceMessage)
                end

                return Default::OpenResult::Opened
            ensure
                FileUtils.rm_r(staging)
            end

            rescue exception
                reason = exception.message || exception.class.name
                message = (ISM::Port::Default::FailedToOpenPortReasonText % {@name.to_json[1...-1], reason})
                Core::Notification.runningProcess(message: message, failed: true)
                return Default::OpenResult::Failed
        end

        # Clones only the master branch into the private staging directory.
        # Example: a local port URL uses the same shallow checkout as an HTTPS URL.
        private def cloneOpeningCheckout(staging : String, checkoutPath : String)
            arguments = ["clone", "--quiet", "--no-local", "--depth", "1", "--single-branch",
                         "--no-tags", "--no-recurse-submodules", "--branch", "master", "--", @url, checkoutPath]
            runSynchronizationGit(path: staging, arguments: arguments, failure: ISM::Port::Default::CouldNotCloneMasterText)

            # Git also accepts a tag named master for --branch, which would leave detached HEAD.
            branch = IO::Memory.new
            runSynchronizationGit(path: checkoutPath, arguments: ["symbolic-ref", "--quiet", "HEAD"],
                                  output: branch, failure: ISM::Port::Default::CouldNotVerifyTheClonedMasterBranchText)

            if branch.to_s.strip != "refs/heads/master"
                raise IO::Error.new(ISM::Port::Default::MissingClonedMasterBranchMessage)
            end
        end

        # Distinguishes an already-open port from a conflicting registration or checkout.
        # Example: the same port name registered for a different URL remains an error.
        private def checkExistingOpen : Default::OpenResult?
            registration = File.info?(filePath, follow_symlinks: false)
            checkout = File.info?(directoryPath, follow_symlinks: false)

            if !registration
                if checkout
                    raise IO::Error.new((ISM::Port::Default::CheckoutExistsWithoutAPortRegistrationAtText % {directoryPath.to_json, filePath.to_json}))
                end

                return nil
            end

            if !registration.file?
                raise IO::Error.new((ISM::Port::Default::InvalidRegistrationFileMessage % {filePath.to_json}))
            end

            registeredPort = self.class.from_json(File.read(filePath))

            if registeredPort.name != @name
                raise IO::Error.new((ISM::Port::Default::RegistrationNameMismatchMessage % {filePath.to_json}))
            end

            if registeredPort.url != @url
                raise IO::Error.new((ISM::Port::Default::RegistrationUrlConflictMessage % {filePath.to_json}))
            end

            if !checkout || !checkout.directory? || !checkedOut?
                raise IO::Error.new((ISM::Port::Default::MissingRegisteredCheckoutMessage % {directoryPath.to_json}))
            end

            return Default::OpenResult::AlreadyOpen
        end

        # Stops port opening from replacing an existing registration or checkout.
        # Example: an already open port can be updated with port synchronize.
        private def openingDestinationExists? : Bool
            return !!File.info?(filePath, follow_symlinks: false) || !!File.info?(directoryPath, follow_symlinks: false)
        end

        # Prompts once per distinct JSON record and keeps approvals pending until all are accepted.
        # Example: multiple software versions with identical JSON get one prompt.
        private def approvePublicKeys(checkoutPath : String, keyring : Core::Security::Keyring) : Array(JSON::Any)?
            accepted = keyring.entries.to_set
            newEntries = Array(JSON::Any).new

            portPublicKeyPaths(checkoutPath: checkoutPath).each do |keyPath|
                entry = Core::Security::Keyring.readPublicKey(path: keyPath)

                if accepted.includes?(entry)
                    next
                end

                Core::Notification.acceptPortPublicKeyQuestion(portName: @name, entry: entry)

                if !Ism.getUserAgreement
                    return nil
                end

                accepted << entry
                newEntries << entry
            end

            return newEntries
        end

        # Finds public key JSON files in the port's software/version directories.
        # Example: Binutils/2.45.0/PublicKey.json is a key description.
        private def portPublicKeyPaths(checkoutPath : String) : Array(String)
            paths = Array(String).new

            Dir.children(checkoutPath).sort.each do |software|
                softwarePath = File.join(checkoutPath, software)
                softwareInfo = File.info?(softwarePath, follow_symlinks: false)

                if software == ".git" || !softwareInfo || !softwareInfo.directory?
                    next
                end

                Dir.children(softwarePath).sort.each do |version|
                    versionPath = File.join(softwarePath, version)
                    versionInfo = File.info?(versionPath, follow_symlinks: false)

                    if !versionInfo || !versionInfo.directory?
                        next
                    end

                    keyPath = File.join(versionPath, Filename::PublicKey)
                    keyInfo = File.info?(keyPath, follow_symlinks: false)

                    if !keyInfo
                        next
                    end

                    if !keyInfo.file?
                        raise ArgumentError.new((ISM::Port::Default::ExpectedARegularPublicKeyFileAtText % {keyPath.to_json}))
                    end

                    paths << keyPath
                end
            end

            return paths
        end

        # Registers the checked-out port after approval and serializes competing opens.
        # Example: two opens of the same name can publish only one checkout.
        private def publishOpenedPort(staging : String, checkoutPath : String, keyring : Core::Security::Keyring, newEntries : Array(JSON::Any)) : Bool
            lockPath = File.join(Ism.settings.rootPath, Path::KeyringDirectory, ".port-open.lock")
            lock = File.open(lockPath, "a")

            begin
                lock.flock_exclusive

                if openingDestinationExists?
                    return false
                end

                registration = File.join(staging, "port.json")
                File.write(registration, to_json)
                keyring.addEntries(newEntries: newEntries)

                File.rename(checkoutPath, directoryPath)

                begin
                    File.rename(registration, filePath)
                rescue exception
                    File.rename(directoryPath, checkoutPath)
                    raise exception
                end

                return true
            ensure
                lock.close
            end
        end

        # Checks for a Git checkout with a commit, even if its working tree is empty.
        # Example: an opened port with only git init is not checked out yet.
        def checkedOut? : Bool
            if !File.exists?(File.join(directoryPath, ".git"))
                return false
            end

            result = Process.run(command: "git", args: ["rev-parse", "--verify", "HEAD^{commit}"],
                                 chdir: directoryPath, output: Process::Redirect::Close,
                                 error: Process::Redirect::Close)
            return result.success?
        end

        # Counts package names that have at least one version's information file.
        # Example: two versions of curl and a README count as one package.
        def availableSoftwareCount : Int32
            return Dir.children(directoryPath).count do |entry|
                hasSoftwareVersion?(softwarePath: File.join(directoryPath, entry))
            end
        end

        # Finds an ISM version entry without reading its metadata or installer.
        # Example: a package directory with only a README has no available versions.
        private def hasSoftwareVersion?(softwarePath : String) : Bool
            if !Dir.exists?(softwarePath) || File.basename(softwarePath).starts_with?(".git")
                return false
            end

            return Dir.children(softwarePath).any? do |version|
                File.file?(File.join(softwarePath, version, Filename::Information))
            end
        end

        # Fetches the registered port and updates its checkout only when the revision changes.
        # Example: a failed fetch leaves the last usable checkout in place.
        def synchronize : Bool
            return synchronizeCheckout(path: directoryPath)

            rescue exception : IO::Error | File::Error
                return false
        end

        # Fetches and updates a port checkout at the given path.
        # Example: port open can inspect a checkout before publishing it.
        private def synchronizeCheckout(path : String, opening : Bool = false) : Bool
            if !prepareSynchronizationCheckout(path: path, opening: opening)
                return false
            end

            previousRevision = synchronizationRevision(path: path, reference: "HEAD")
            fetched = runSynchronizationGit(path: path, arguments: ["fetch", "--depth", "1", "--no-tags", "--no-recurse-submodules", "--", @url, "refs/heads/master"], failure: opening ? ISM::Port::Default::CouldNotFetchMasterText : nil)

            if !fetched
                return false
            end

            failure = opening ? ISM::Port::Default::CouldNotResolveTheFetchedCommitText : nil
            nextRevision = synchronizationRevision(path: path, reference: "FETCH_HEAD", failure: failure)

            if nextRevision.nil?
                return false
            end

            if previousRevision == nextRevision
                return true
            end

            return updateSynchronizationCheckout(path: path, revision: nextRevision, opening: opening)
        end

        # Initializes a new port directory and reuses a checkout already opened by ISM.
        # Example: a registered port with no .git directory starts with git init.
        private def prepareSynchronizationCheckout(path : String, opening : Bool) : Bool
            Dir.mkdir_p(path)

            if File.exists?(File.join(path, ".git"))
                return true
            end

            return runSynchronizationGit(path: path, arguments: ["init"], failure: opening ? ISM::Port::Default::CouldNotInitializeTheGitCheckoutText : nil)
        end

        # Returns the commit resolved by a Git reference, or nil if it is missing.
        # Example: an initialized port with no checkout has no HEAD commit.
        private def synchronizationRevision(path : String, reference : String, failure : String? = nil) : String?
            output = IO::Memory.new
            success = runSynchronizationGit(path: path, arguments: ["rev-parse", "--verify", "#{reference}^{commit}"], output: output, failure: failure)

            if !success
                return nil
            end

            return output.to_s.strip
        end

        # Checks out the fetched commit and protects local edits and untracked files.
        # Example: a locally edited installer leaves the old checkout intact and reports a failed sync.
        private def updateSynchronizationCheckout(path : String, revision : String, opening : Bool) : Bool
            status = IO::Memory.new
            clean = runSynchronizationGit(path: path, arguments: ["status", "--porcelain", "--untracked-files=all"], output: status, failure: opening ? ISM::Port::Default::CouldNotInspectTheWorkingTreeText : nil)

            if !clean || !status.to_s.empty?
                if opening
                    raise IO::Error.new(ISM::Port::Default::CouldNotCheckOutTheFetchedCommitBecauseText)
                end

                return false
            end

            return runSynchronizationGit(path: path, arguments: ["checkout", "--quiet", "--no-overwrite-ignore", "-B", "master", revision], failure: opening ? ISM::Port::Default::CouldNotCheckOutTheFetchedCommitText : nil)
        end

        # Runs Git with separate arguments in the port directory.
        # Example: a remote URL containing spaces is passed as one argument.
        private def runSynchronizationGit(path : String, arguments : Array(String), output = Process::Redirect::Close, failure : String? = nil) : Bool
            diagnostics = failure ? IO::Memory.new : nil
            result = Process.run(command: "git", args: arguments, chdir: path, output: output, error: diagnostics || Process::Redirect::Close)

            if failure && diagnostics && !result.success?
                detail = gitFailureDetail(diagnostics: diagnostics.to_s, exitCode: result.exit_code)
                raise IO::Error.new((ISM::Port::Default::GitFailureDetails % {failure, detail}))
            end

            return result.success?
        end

        # Shows Git's reason without printing credentials, URL queries or control characters.
        # Example: a TLS rejection displays Git's certificate diagnostic.
        private def gitFailureDetail(diagnostics : String, exitCode : Int32) : String
            detail = diagnostics.gsub(Default::GitUrlCredentialsPattern, "\\1")
            detail = detail.gsub(Default::GitUrlQueryPattern, "\\1?[redacted]")
            detail = detail.gsub(Default::GitControlCharacterPattern, "").strip

            if detail.empty?
                return (ISM::Port::Default::GitExitedWithStatusText % {exitCode})
            end

            return detail
        end

    end

end
