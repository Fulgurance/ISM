module ISM

    class Port

        include ISM::Core::Data::Exportable

        getter name : String
        getter url : String

        getter localDirectory : Bool = false

        @[ISM::Core::Data::Ignore]
        getter synchronizationFailure : String? = nil

        def initialize( @name = String.new,
                        @url = String.new,
                        @localDirectory = false)
        end

        # Identifies a port opened from a local Git or plain-directory source.
        # Example: an absolute source path is displayed as a local port.
        def local? : Bool
            return @localDirectory || @url.starts_with?("/")
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        # Marks display labels without changing the software name used by the resolver.
        # Example: a local port named Demo is displayed as [/]Demo.
        def displayName : String
            if local?
                return "#{Default::LocalPrefix}#{@name}"
            end

            return "#{Default::RemotePrefix}#{@name}"
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        # Colours the local marker and name together wherever a port is displayed.
        # Example: [/]Demo has the port-name colour, while its path is light purple.
        def colouredDisplayName(remoteColour = ISM::Core::Colour::Default::PortName) : String
            if local?
                return displayName.colorize(ISM::Core::Colour::Default::PortName).to_s
            end

            return displayName.colorize(remoteColour).to_s
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        # Formats the absolute local source path for terminal notices and search.
        # Example: a path with spaces stays quoted and appears in light purple.
        def colouredLocalPath : String
            return @url.inspect.colorize(ISM::Core::Colour::Default::BrightMagenta).to_s
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        # Resolves the display prefix of a port without changing its registered name.
        # Example: an unknown port keeps the normal @ prefix.
        def self.displayName(name : String) : String
            port = Ism.ports.find { |entry| entry.name == name }

            if port
                return port.displayName
            end

            return "#{Default::RemotePrefix}#{name}"
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        # Colours a registered port name and keeps the caller’s existing colour for remote ports.
        # Example: dependency output retains the original remote colour.
        def self.colouredDisplayName(name : String, remoteColour = ISM::Core::Colour::Default::Red) : String
            port = Ism.ports.find { |entry| entry.name == name }

            if port
                return port.colouredDisplayName(remoteColour: remoteColour)
            end

            return ("#{Default::RemotePrefix}#{name}").colorize(remoteColour).to_s
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        # Colours each part of a local failure while keeping the full source path readable.
        # Example: an opening failure uses white text and a light-purple path.
        private def localFailureMessage(prefix : String, reason : String?, failureColour = ISM::Core::Colour::Default::Red) : String
            return "#{prefix.colorize(failureColour).to_s}#{colouredDisplayName}#{Default::LocalPortSourceText.colorize(failureColour).to_s}#{colouredLocalPath}#{Core::Notification.colourReasonLabels(text: "#{Default::LocalFailureReasonText}#{reason.to_s}", textColour: failureColour)}"
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        def self.filePathPrefix : String
            return "#{Ism.hostSettings.targetPath}#{Path::PortsDirectory}"
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        def self.directoryPathPrefix : String
            return "#{Ism.hostSettings.targetPath}#{Path::SoftwaresDirectory}"
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        def self.exists(name : String) : Bool
            Dir.glob("#{self.filePathPrefix}/*.inf").each do |port|
                filename = File.basename(port, ".inf")

                if filename.downcase == name.downcase || "#{Default::RemotePrefix}#{filename.downcase}" == name.downcase || "#{Default::LocalPrefix}#{filename.downcase}" == name.downcase
                    return true
                end
            end

            return false

            rescue exception
                ISM::Error.report(exception)
        end

        def self.delete(name : String)
            lockPath = File.join(Ism.hostSettings.targetPath, Path::KeyringDirectory, ".port-open.lock")

            File.open(lockPath, "a") do |lock|
                lock.flock_exclusive

                Dir.glob("#{self.filePathPrefix}/*.inf").each do |port|
                    filename = File.basename(port, ".inf")

                    if filename.downcase == name.downcase || "#{Default::RemotePrefix}#{filename.downcase}" == name.downcase || "#{Default::LocalPrefix}#{filename.downcase}" == name.downcase
                        File.delete("#{self.filePathPrefix}#{filename}.inf")
                        FileUtils.rm_r("#{self.directoryPathPrefix}#{filename}")
                        break
                    end
                end
            end

            rescue exception
                ISM::Error.report(exception)
        end

        def self.filePath(name : String) : String
            return "#{filePathPrefix}#{name}.inf"
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        def self.directoryPath(name : String) : String
            return "#{directoryPathPrefix}#{name}"
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        def self.loadConfiguration(path = filePath)
            return readData(path)

            rescue exception
                ISM::Error.report(exception)
        end

        def self.softwareNumber(name : String) : Int32
            return Dir.glob("#{self.directoryPath(name)}/*").count { |path| Dir.exists?(path) }

            rescue exception
                ISM::Error.report(exception)
        end

        def filePath : String
            return "#{self.class.filePathPrefix}#{@name}.inf"
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        def directoryPath : String
            return "#{self.class.directoryPathPrefix}#{@name}"
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        def softwareNumber
            return self.class.softwareNumber(@name)
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        def writeConfiguration
            Core::OperationGuard.publishConfiguration(path: filePath, configuration: self)

            rescue exception
                ISM::Error.report(exception)
        end

        # Fetches a new port into a staging directory and asks about its unfamiliar keys.
        # Example: declining a key leaves the port unregistered and the keyring untouched.
        def open : Default::OpenResult
            if !@name.matches?(Default::PortNamePattern)
                raise ArgumentError.new((ISM::Port::Default::InvalidPortNameText % {@name.inspect}))
            end

            existing = checkExistingOpen

            if existing
                return existing
            end

            parent = File.dirname(directoryPath)
            staging = File.join(parent, "#{Default::OpeningDirectoryPrefix}#{Random::Secure.hex(12)}")
            Dir.mkdir(staging, 0o700)

            begin
                checkoutPath = File.join(staging, @name)

                if @localDirectory
                    stageLocalDirectory(checkoutPath: checkoutPath)
                else
                    cloneOpeningCheckout(staging: staging, checkoutPath: checkoutPath)
                    validateTree(checkoutPath)
                end

                keyring = Core::Security::Keyring.new(targetPath: Ism.hostSettings.targetPath)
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

                if local?
                    message = localFailureMessage(prefix: Default::LocalOpeningFailureText, reason: reason,
                                                  failureColour: ISM::Core::Colour::Default::White)
                else
                    portName = @name.inspect[1...-1].colorize(ISM::Core::Colour::Default::PortName)
                    message = Core::Notification.colourReasonLabels(text: Default::FailedToOpenPortReasonText % {portName, reason})
                end
                Core::Notification.runningProcess(message: message, failed: true)
                return Default::OpenResult::Failed
        end

        # Copies valid recipes from the local source into an unpublished checkout.
        # Example: documentation beside a recipe is not loaded as software metadata.
        private def stageLocalDirectory(checkoutPath : String)
            source = File.realpath(@url)
            managed = File.realpath(self.class.directoryPathPrefix)

            if source == managed || source.starts_with?("#{managed}/") || managed.starts_with?("#{source.chomp('/')}/")
                raise ArgumentError.new(Default::InvalidLocalSource % {source})
            end

            Dir.mkdir(checkoutPath)
            copyDescriptor(source, checkoutPath)
            kind = Component.descriptor(checkoutPath, @name, "Port")["TYPE"].first

            if kind != "Software"
                Dir.children(source).reject(&.starts_with?(".")).each do |entry|
                    child = File.join(source, entry)

                    unless localDirectoryEntry?(child)
                        next
                    end
                    if Dir.children(child).any? { |name| localDirectoryEntry?(File.join(child, name)) }
                        raise ArgumentError.new("Unexpected software versions in #{child}")
                    end

                    target = File.join(checkoutPath, entry)
                    Dir.mkdir(target)
                    copyDescriptor(child, target)

                    if kind == "Component"
                        fields = Component.descriptor(target, entry, kind)
                        role = fields["TYPE"]?.try(&.first)

                        if role && (file = Component::Managed::Default::Catalogues[role]?)
                            contents = PatchInformation.readRegular(File.join(child, file))
                            File.write(File.join(target, file), contents)
                        end
                    end
                end
                validateTree(checkoutPath)
                return
            end

            count = 0

            Dir.children(source).sort.each do |softwareName|
                softwarePath = File.join(source, softwareName)

                if !localDirectoryEntry?(path: softwarePath)
                    next
                end

                if File.exists?(File.join(softwarePath, Filename::Information))
                    raise ArgumentError.new("Unexpected unversioned entry in #{softwarePath}")
                end

                destination = File.join(checkoutPath, softwareName)
                Dir.mkdir_p(destination)
                filename = Software::Versions::Default::Filename
                historyPath = File.join(destination, filename)
                File.write(historyPath, PatchInformation.readRegular(path: File.join(softwarePath, filename)))
                history = Software::Versions.read(path: historyPath)

                advisory = Core::Security::Vulnerability::Default::Filename
                catalogue = File.join(softwarePath, advisory)

                if File.info?(catalogue, follow_symlinks: false)
                    destination = File.join(checkoutPath, softwareName)
                    Dir.mkdir_p(destination)
                    copy = File.join(destination, advisory)
                    File.write(copy, PatchInformation.readRegular(path: catalogue))
                    Core::Security::Vulnerability.readCatalogue(path: copy)
                end

                Dir.children(softwarePath).sort.each do |version|
                    versionPath = File.join(softwarePath, version)

                    if !localDirectoryEntry?(path: versionPath)
                        next
                    end

                    informationPath = File.join(versionPath, Filename::Information)
                    installerPath = File.join(versionPath, Filename::Installer)

                    if !File.info?(informationPath, follow_symlinks: false) && !File.info?(installerPath, follow_symlinks: false)
                        next
                    end

                    stagedVersion = File.join(checkoutPath, softwareName, version)
                    copyLocalRecipe(source: versionPath, destination: stagedVersion)
                    validateLocalRecipe(path: stagedVersion, softwareName: softwareName, version: version, history: history)
                    count += 1
                end
            end

            if count == 0
                raise ArgumentError.new(Default::MissingLocalRecipes % {source})
            end
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        # Identifies real directories without following links in the source tree.
        # Example: a README alongside software directories is skipped.
        private def localDirectoryEntry?(path : String) : Bool
            return File.info?(path, follow_symlinks: false).try { |info| info.directory? } || false
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        # Copies recipe directories and regular files without importing links or special files.
        # Example: a link to a file outside a recipe is rejected.
        private def copyLocalRecipe(source : String, destination : String)
            pending = [{source, destination}]

            until pending.empty?
                sourcePath, destinationPath = pending.pop
                info = File.info(sourcePath, follow_symlinks: false)

                if info.directory?
                    Dir.mkdir_p(destinationPath)
                    Dir.children(sourcePath).each do |entry|
                        pending << {File.join(sourcePath, entry), File.join(destinationPath, entry)}
                    end
                elsif info.file?
                    File.copy(sourcePath, destinationPath)
                else
                    raise ArgumentError.new(Default::InvalidLocalEntry % {sourcePath})
                end
            end
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        # Checks the staged recipe against the layout used by the installed software database.
        # Example: Hello/1.0.0 must declare Hello and version 1.0.0.
        private def copyDescriptor(source, destination)
            contents = PatchInformation.readRegular(path: File.join(source, Filename::Information))
            File.write(File.join(destination, Filename::Information), contents)
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        private def validateHistories(previous : String, candidate : String)
            Dir.children(previous).each do |name|
                file = Software::Versions::Default::Filename
                source = File.join(previous, name, file)

                if !name.starts_with?(".") && File.file?(source)
                    old = Software::Versions.read(source)
                    old.validateSuccessor(Software::Versions.read(File.join(candidate, name, file)))
                end
            end
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        private def validateTree(root)
            kind = Component.descriptor(root, @name, "Port")["TYPE"].first

            Dir.children(root).each do |entry|
                if entry.starts_with?(".") || entry == Filename::Information
                    next
                end

                path = File.join(root, entry)

                unless localDirectoryEntry?(path)
                    next
                end
                if kind == "Software"
                    if File.exists?(File.join(path, Filename::Information))
                        raise ArgumentError.new("Unexpected unversioned entry in #{path}")
                    end
                    history = Software::Versions.read(File.join(path, Software::Versions::Default::Filename))
                    advisory = File.join(path, Core::Security::Vulnerability::Default::Filename)

                    if File.info?(advisory, follow_symlinks: false)
                        Core::Security::Vulnerability.readCatalogue(path: advisory)
                    end

                    Dir.children(path).each do |version|
                        folder = File.join(path, version)

                        unless localDirectoryEntry?(folder)
                            next
                        end

                        validateLocalRecipe(path: folder, softwareName: entry, version: version, history: history)
                    end
                else
                    if Dir.children(path).any? { |name| localDirectoryEntry?(File.join(path, name)) }
                        raise ArgumentError.new("Unexpected software versions in #{path}")
                    end

                    fields = Component.descriptor(path, entry, kind)
                    role = fields["TYPE"]?.try(&.first)

                    if kind == "Component" && role && Component::Managed.value?(role)
                        Component::Managed.catalogue(path, role, fields)
                    end
                end
            end
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        private def validateLocalRecipe(path : String, softwareName : String, version : String, history : Software::Versions)
            # Resolve substitutions against this candidate, even when a different revision is open.
            family = history.family(version: version)
            information = Software::Information::Parser.fromInformationFile(path: File.join(path, Filename::Information), versionFamily: family)

            if information.port != @name || information.name != softwareName || information.version != version
                raise ArgumentError.new(Default::LocalRecipeIdentityMismatch)
            end


            installer = File.info?(File.join(path, Filename::Installer), follow_symlinks: false)

            if information.languageClass ? installer : (installer ? !installer.file? : !information.declarativeRecipe?)
                raise ArgumentError.new(Default::MissingLocalInstaller)
            end
        rescue exception
            raise ArgumentError.new(Default::InvalidLocalRecipe % {path, exception.message})
        end

        private def sharedCheckoutSource
            unless Ism.planningRoot
                return @url
            end

            cache = File.join(File.dirname(CommandLine::Settings.filePath), Storage::Default::Catalogue, Digest::SHA256.hexdigest(@url))

            Dir.mkdir_p(path: cache, mode: Storage::Default::PrivateMode)

            unless File.realpath(cache) == cache && File.info(cache).owner_id == LibC.geteuid.to_s
                raise ArgumentError.new(Storage::Default::Unsafe)
            end

            runSynchronizationGit(path: cache, arguments: ["init", "--bare", "--quiet"], failure: Default::CouldNotInitializeTheGitCheckoutText)
            runSynchronizationGit(path: cache, arguments: ["fetch", "--depth", "1", "--no-tags", "--no-recurse-submodules", "--", @url, "+refs/heads/master:refs/heads/master"], failure: Default::CouldNotCloneMasterText)
            cache
        rescue failure
            ISM::Error.propagate(failure)
        end

        # Clones only the master branch into the private staging directory.
        # Example: a local port URL uses the same shallow checkout as an HTTPS URL.
        def self.validateRemote(source : String)
            uri = URI.parse(source)

            unless source.starts_with?("https://") && !uri.host.to_s.empty? && !uri.user && !uri.password && !uri.fragment && !uri.query
                raise ArgumentError.new(Default::SecureRemote)
            end
        rescue failure
            ISM::Error.propagate(failure)
        end

        private def cloneOpeningCheckout(staging : String, checkoutPath : String)
            source = sharedCheckoutSource
            arguments = ["clone", "--quiet", "--no-local", "--depth", "1", "--single-branch",
                         "--no-tags", "--no-recurse-submodules", "--branch", "master", "--", source, checkoutPath]

            runSynchronizationGit(path: staging, arguments: arguments, failure: ISM::Port::Default::CouldNotCloneMasterText)

            if source != @url
                runSynchronizationGit(path: checkoutPath, arguments: ["remote", "set-url", "origin", @url], failure: Default::CouldNotCloneMasterText)
            end

            # Git also accepts a tag named master for --branch, which would leave detached HEAD.
            branch = IO::Memory.new
            runSynchronizationGit(path: checkoutPath, arguments: ["symbolic-ref", "--quiet", "HEAD"],
                                  output: branch, failure: ISM::Port::Default::CouldNotVerifyTheClonedMasterBranchText)

            if branch.to_s.strip != "refs/heads/master"
                raise IO::Error.new(ISM::Port::Default::MissingClonedMasterBranchMessage)
            end
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        # Distinguishes an already-open port from a conflicting registration or checkout.
        # Example: the same port name registered for a different URL remains an error.
        private def checkExistingOpen : Default::OpenResult?
            registration = File.info?(filePath, follow_symlinks: false)
            checkout = File.info?(directoryPath, follow_symlinks: false)

            if !registration
                if checkout
                    raise IO::Error.new((ISM::Port::Default::CheckoutExistsWithoutAPortRegistrationAtText % {directoryPath.inspect, filePath.inspect}))
                end

                return nil
            end

            if !registration.file?
                raise IO::Error.new((ISM::Port::Default::InvalidRegistrationFileMessage % {filePath.inspect}))
            end

            registeredPort = self.class.readData(filePath)

            if registeredPort.name != @name
                raise IO::Error.new((ISM::Port::Default::RegistrationNameMismatchMessage % {filePath.inspect}))
            end

            if registeredPort.url != @url || registeredPort.localDirectory != @localDirectory
                raise IO::Error.new((ISM::Port::Default::RegistrationUrlConflictMessage % {filePath.inspect}))
            end

            if !checkout || !checkout.directory? || !checkedOut?
                raise IO::Error.new((ISM::Port::Default::MissingRegisteredCheckoutMessage % {directoryPath.inspect}))
            end

            return Default::OpenResult::AlreadyOpen
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        # Stops port opening from replacing an existing registration or checkout.
        # Example: an already open port can be updated with port synchronize.
        private def openingDestinationExists? : Bool
            return !!File.info?(filePath, follow_symlinks: false) || !!File.info?(directoryPath, follow_symlinks: false)
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        private def acceptKey(entry : ISM::Software::PublicKey) : Bool
            Core::Notification.acceptPortPublicKeyQuestion(port: self, entry: entry)
            answer = Ism.getUserAgreement
            puts
            answer
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        # Prompts once per distinct INF record and keeps approvals pending until all are accepted.
        # Example: multiple software versions with identical INF get one prompt.
        private def approvePublicKeys(checkoutPath : String, keyring : Core::Security::Keyring) : Array(ISM::Software::PublicKey)?
            accepted = keyring.entries.to_set
            newEntries = Array(ISM::Software::PublicKey).new

            portPublicKeyPaths(checkoutPath: checkoutPath).each do |keyPath|
                entry = Core::Security::Keyring.readPublicKey(path: keyPath)

                if accepted.includes?(entry)
                    next
                end

                display = Core::KernelCalculationOutput.activeTerminalDisplay
                acceptedKey = display ? display.duringPrompt { acceptKey(entry) } : acceptKey(entry)

                if !acceptedKey
                    return nil
                end

                accepted << entry
                newEntries << entry
            end

            return newEntries
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        # Finds public key INF files in the port's software/version directories.
        # Example: Binutils/2.45.0/PublicKey.inf is a key description.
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
                        raise ArgumentError.new((ISM::Port::Default::ExpectedARegularPublicKeyFileAtText % {keyPath.inspect}))
                    end

                    paths << keyPath
                end
            end

            return paths
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        # Registers the checked-out port after approval and serializes competing opens.
        # Example: two opens of the same name can publish only one checkout.
        private def publishOpenedPort(staging : String, checkoutPath : String, keyring : Core::Security::Keyring, newEntries : Array(ISM::Software::PublicKey)) : Bool
            lockPath = File.join(Ism.hostSettings.targetPath, Path::KeyringDirectory, ".port-open.lock")
            lock = File.open(lockPath, "a")

            begin
                lock.flock_exclusive

                if openingDestinationExists?
                    return false
                end

                registration = File.join(staging, "port.inf")
                File.write(registration, toData)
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
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        # Checks for a Git checkout with a commit, even if its working tree is empty.
        # Example: an opened port with only git init is not checked out yet.
        def checkedOut? : Bool
            if @localDirectory
                return Dir.exists?(directoryPath) && availableSoftwareCount > 0
            end

            if !File.exists?(File.join(directoryPath, ".git"))
                return false
            end

            result = ISM::Log.run(command: "git", args: ["rev-parse", "--verify", "HEAD^{commit}"],
                                 chdir: directoryPath, output: Process::Redirect::Close,
                                 error: Process::Redirect::Close)
            return result.success?
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        # Counts package names that have at least one version's information file.
        # Example: two versions of curl and a README count as one package.
        def availableSoftwareCount : Int32
            availableSoftwareCount { |_| }
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        def availableSoftwareCount(& : String ->) : Int32
            return Dir.children(directoryPath).count do |entry|
                found = hasSoftwareVersion?(softwarePath: File.join(directoryPath, entry))

                if found
                    yield entry
                end
                found
            end
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        # Finds an ISM version entry without reading its metadata or installer.
        # Example: a package directory with only a README has no available versions.
        private def hasSoftwareVersion?(softwarePath : String) : Bool
            if !Dir.exists?(softwarePath) || File.basename(softwarePath).starts_with?(".git")
                return false
            end

            if File.file?(File.join(softwarePath, Filename::Information))
                return true
            end
            return Dir.children(softwarePath).any? do |version|
                File.file?(File.join(softwarePath, version, Filename::Information))
            end
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        # Fetches the registered port and updates its checkout only when the revision changes.
        # Example: a failed fetch leaves the last usable checkout in place.
        def synchronize : Bool
            @synchronizationFailure = nil

            if @localDirectory
                synchronizeLocalDirectory
            else
                synchronizeCheckout(path: directoryPath)
            end

            return true
        rescue exception
            reason = exception.message || exception.class.name
            @synchronizationFailure = reason.gsub(Default::GitControlCharacterPattern, "")
            return false
        end

        # Refreshes a plain-directory port after validation and any new public key approvals.
        # Example: an invalid refresh leaves the previous snapshot available.
        private def synchronizeLocalDirectory : Bool
            staging = File.join(File.dirname(directoryPath), "#{Default::OpeningDirectoryPrefix}#{Random::Secure.hex(12)}")
            Dir.mkdir(staging, 0o700)

            published = false
            previous = File.join(staging, "previous")

            begin
                checkout = File.join(staging, @name)
                stageLocalDirectory(checkoutPath: checkout)
                validateHistories(directoryPath, checkout)
                keyring = Core::Security::Keyring.new(targetPath: Ism.hostSettings.targetPath)
                newEntries = approvePublicKeys(checkoutPath: checkout, keyring: keyring)

                if !newEntries
                    raise ArgumentError.new(Default::PublicKeyDeclined)
                end

                publishLocalRefresh(staging: staging, checkout: checkout, keyring: keyring, newEntries: newEntries)
                published = true
            ensure
                if published || !File.info?(previous, follow_symlinks: false)
                    FileUtils.rm_r(staging)
                end
            end
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        # Replaces the snapshot under the port lock and restores it if publication fails.
        # Example: staging an update cannot replace a different port registration.
        private def publishLocalRefresh(staging : String, checkout : String, keyring : Core::Security::Keyring, newEntries : Array(ISM::Software::PublicKey))
            lockPath = File.join(Ism.hostSettings.targetPath, Path::KeyringDirectory, ".port-open.lock")

            File.open(lockPath, "a") do |lock|
                lock.flock_exclusive
                registered = self.class.readData(filePath)

                if registered.name != @name || registered.url != @url || !registered.localDirectory
                    raise IO::Error.new(Default::ChangedLocalRegistration)
                end

                keyring.addEntries(newEntries: newEntries)
                previous = File.join(staging, "previous")

                if File.info?(directoryPath, follow_symlinks: false)
                    File.rename(directoryPath, previous)
                end

                begin
                    File.rename(checkout, directoryPath)
                rescue exception
                    if File.info?(previous, follow_symlinks: false)
                        begin
                            File.rename(previous, directoryPath)
                        rescue rollbackError
                            raise IO::Error.new(Default::LocalRefreshRollbackFailure % {previous, rollbackError.message})
                        end
                    end

                    raise exception
                end
            end
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        # Fetches master and updates the registered checkout when the commit changes.
        # Example: a failed fetch records Git’s reason and keeps the current checkout.
        private def synchronizeCheckout(path : String)
            prepareSynchronizationCheckout(path: path)
            previousRevision = synchronizationRevision(path: path, reference: "HEAD")
            runSynchronizationGit(path: path, arguments: ["fetch", "--depth", "1", "--no-tags", "--no-recurse-submodules", "--", @url, "refs/heads/master"],
                                  failure: Default::CouldNotFetchMasterText)

            nextRevision = synchronizationRevision(path: path, reference: "FETCH_HEAD", failure: Default::CouldNotResolveTheFetchedCommitText)

            if !nextRevision || previousRevision == nextRevision
                validateTree(path)
                return
            end

            # Check the fetched tree in isolation before moving the live checkout.
            stage = File.join(File.dirname(path), "#{Default::OpeningDirectoryPrefix}#{Random::Secure.hex(12)}")
            Dir.mkdir(stage, 0o700)
            candidate = File.join(stage, @name)

            begin
                runSynchronizationGit(path: path, arguments: ["worktree", "add", "--detach", candidate, nextRevision])
                validateTree(candidate)
                validateHistories(path, candidate)
            ensure
                if File.exists?(File.join(candidate, ".git"))
                    runSynchronizationGit(path: path, arguments: ["worktree", "remove", "--force", candidate])
                end
                FileUtils.rm_rf(stage)
            end
            updateSynchronizationCheckout(path: path, revision: nextRevision)
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        # Initializes a new port directory and reuses a checkout already opened by ISM.
        # Example: a registered port with no .git directory starts with git init.
        private def prepareSynchronizationCheckout(path : String)
            Dir.mkdir_p(path)

            if !File.exists?(File.join(path, ".git"))
                runSynchronizationGit(path: path, arguments: ["init"], failure: Default::CouldNotInitializeTheGitCheckoutText)
            end
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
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
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        # Checks out the fetched commit and protects local edits and untracked files.
        # Example: a locally edited installer leaves the old checkout intact and reports a failed sync.
        private def updateSynchronizationCheckout(path : String, revision : String)
            status = IO::Memory.new
            runSynchronizationGit(path: path, arguments: ["status", "--porcelain", "--untracked-files=all"],
                                  output: status, failure: Default::CouldNotInspectTheWorkingTreeText)

            if !status.to_s.empty?
                raise IO::Error.new(Default::DirtySynchronizationCheckoutText)
            end

            runSynchronizationGit(path: path, arguments: ["checkout", "--quiet", "--no-overwrite-ignore", "-B", "master", revision],
                                  failure: Default::CouldNotCheckOutTheFetchedCommitText)
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        # Runs Git with separate arguments in the port directory.
        # Example: a remote URL containing spaces is passed as one argument.
        private def runSynchronizationGit(path : String, arguments : Array(String), output = Process::Redirect::Close, failure : String? = nil) : Bool
            diagnostics = failure ? IO::Memory.new : nil

            transport = arguments.first.in?("clone", "fetch")
            protocol = "https"

            if transport
                source = arguments[arguments.index("--").not_nil! + 1]

                if source.starts_with?("/")
                    protocol = "file"
                else
                    self.class.validateRemote(source: source)
                end
            end

            restrictions = Default::GitRestrictions + ["-c", "protocol.#{protocol}.allow=always"]

            result = ISM::Log.run(command: "git", args: restrictions + arguments,
                env: {"GIT_ALLOW_PROTOCOL" => protocol, "GIT_CONFIG_NOSYSTEM" => "1", "GIT_CONFIG_GLOBAL" => "/dev/null", "GIT_TERMINAL_PROMPT" => "0", "PATH" => "/usr/bin:/bin"},
                clear_env: true, chdir: path, output: output, error: diagnostics || Process::Redirect::Close)

            if failure && diagnostics && !result.success?
                detail = gitFailureDetail(diagnostics: diagnostics.to_s, exitCode: result.exit_code)
                raise IO::Error.new((ISM::Port::Default::GitFailureDetails % {failure, detail}))
            end

            return result.success?
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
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
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

    end
end
