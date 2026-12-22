module ISM

    class Software

        module Default

            ServiceMode = 0o755
            KernelOptionYieldInterval = 64

            InvalidAddition = "Invalid or duplicate additional source %s."
            UnverifiedAddition = "Verify the additional sources before extraction."
            MissingAdditionDirectory = "The archive does not contain the expected source directory %s."
            AdditionName = /\A[A-Za-z0-9_+.-]+\z/
            MakeCaIsolationFailure = "Cannot isolate the staged certificate store."
            MissingCertificateOutput = "Missing or empty staged certificate output %s."
            MakeCaFailure = "Failed to generate the staged certificate store."
            InstallationFilePrefix = ".ism-install-"
            InvalidDefaultSymlinkText = "Expected a canonical installed link path and a nonempty target"
            InvalidDefaultSymlinkSeriesText = "Expected a major or minor version series: %s"
            DefaultSymlinkTargetMustBeStagedText = "Default symlink %s must point to a staged target: %s"
            DefaultSymlinkParentOutsideStagingText = "Default symlink %s has a parent outside the staging directory"
            InvalidInstalledSymlinkPathText = "Expected an absolute installed symlink path: %s"
            InstalledSymlinkReplacementMustBeStagedText = "The declared replacement is not a staged symlink: %s"
            CannotReplaceInstalledSymlinkText = "Cannot replace the installed symlink: %s"
            MajorMinorVersionSeriesFormat = "%d.%d"
            DefaultSymlinkVersionSeriesPattern = /\A(0|[1-9][0-9]*)(\.(0|[1-9][0-9]*))?\z/

            NetworkSetupFailure = "Could not copy the resolver configuration (%s)."
            ChrootOwnershipRequiresOfflineRoot = "Chroot ownership setup requires an offline target root"
            PythonCommandFormat = "%s %s"
            PythonPipCommandFormat = "%s -m pip %s"




            CouldNotLoadTheAcceptedSourcePublicKeyText = "Could not load the accepted source public key"
            DownloadFailedText = "Download failed"
            CouldNotDownloadReasonText = "Could not download %s%s. Reason: %s"
            ExpectedAnHttpOrHttpsDownloadUrlText = "Expected an HTTP or HTTPS download URL"
            DownloadFailedAfterAttemptsText = "Download failed after %s attempts: %s"
            DownloadRetryNotice = "\r\u001b[2KDownload attempt %s/%s failed: %s. Retrying in %s seconds."
            DownloadRedirectLoopAtText = "Download redirect loop at %s"
            DownloadExceededRedirectsText = "Download exceeded %s redirects"
            TlsCertificateVerificationFailedAtText = "TLS certificate verification failed at %s: %s"
            TlsErrorAtText = "TLS error at %s: %s"
            NetworkErrorAtText = "Network error at %s: %s"
            HttpAtSentNoRedirectLocationText = "HTTP %s at %s sent no redirect location"
            IncompleteResponseFromReceivedOfBytesText = "Incomplete response from %s: received %s of %s bytes"
            CannotWriteText = "Cannot write %s: %s"
            SizeUnknownText = "size unknown"
            ChecksumVerificationFailedText = "Checksum verification failed"
            Sha512ChecksumMismatchForThisFileText = "SHA-512 checksum mismatch for this file."
            InvalidSha512ChecksumFileText = "Invalid SHA-512 checksum file: %s"
            SignatureVerificationFailedText = "Signature verification failed"
            TheChecksumSignatureCouldNotBeVerifiedWithText = "The checksum signature could not be verified with the public key."

            SourcesArchiveBaseName = "Sources"
            SourcesPublicKeyBaseFileName = "PublicKey"
            PatchesArchiveBaseName = "Patches"
            MainBuildDirectoryEntry = "MainBuild"
            PublicKeyExtensionName = ".cert"
            ArchiveExtensionName = ".tar.xz"
            ArchiveSha512ExtensionName = "#{ArchiveExtensionName}.sha512"
            ArchiveSignatureExtensionName = "#{ArchiveExtensionName}.sig"
            SourcesArchiveName = "#{SourcesArchiveBaseName}#{ArchiveExtensionName}"
            SourcesSha512ArchiveName = "#{SourcesArchiveBaseName}#{ArchiveSha512ExtensionName}"
            SourcesSignatureArchiveName = "#{SourcesArchiveBaseName}#{ArchiveSignatureExtensionName}"
            SourcesPublicKeyFileName = "#{SourcesPublicKeyBaseFileName}#{PublicKeyExtensionName}"
            SourcesDirectoryName = "Sources/"
            DownloadAttempts = 3
            DownloadRedirectLimit = 8
            DownloadConnectTimeout = 10.seconds
            DownloadReadTimeout = 20.seconds
            DownloadRetryDelayLimit = 10
            DownloadRedirectStatuses = {HTTP::Status::MOVED_PERMANENTLY,
                                        HTTP::Status::FOUND,
                                        HTTP::Status::SEE_OTHER,
                                        HTTP::Status::TEMPORARY_REDIRECT,
                                        HTTP::Status::PERMANENT_REDIRECT}
            DownloadRetryStatuses = {HTTP::Status::REQUEST_TIMEOUT,
                                     HTTP::Status::TOO_MANY_REQUESTS,
                                     HTTP::Status::INTERNAL_SERVER_ERROR,
                                     HTTP::Status::BAD_GATEWAY,
                                     HTTP::Status::SERVICE_UNAVAILABLE,
                                     HTTP::Status::GATEWAY_TIMEOUT}

        end

        delegate autoBuildKernel, autoDeployServices, to: Ism.settings

        delegate rootPath, toolsPath, sourcesPath, makeOptions, chrootSystemTarget,
                 systemTarget, systemTargetArchitecture, systemTargetOs, systemTargetAbi,
                 systemId, systemName, systemFullName, systemRelease, systemVersion, systemVersionId,
                 systemVariant, systemVariantId, systemBuildId, systemCodeName, systemCpeName,
                 systemAnsiColor, systemDescription, systemHomeUrl, systemSupportUrl,
                 systemBugReportUrl, systemPrivacyPolicyUrl, to: Ism.settings

        delegate handleChroot, to: Ism.targetSystemInformation

        delegate version, name, versionName, passEnabled, to: @information

        delegate mainKernelName, mainKernelVersion,
                 selectedKernel, kernelIsSelected, cleanKernelSources,
                 loadNeededKernelOptions, generateKernelConfiguration, buildKernel,
                 installKernel, kernelSourcesPath, to: Ism

        private class RetryableDownloadError < Exception

            getter retryAfter : Time::Span

            # Carries the reason for retrying and any short delay requested by the server.
            # Example: an HTTP 429 may request a two-second wait.
            def initialize(message : String, @retryAfter = 0.seconds, cause : Exception? = nil)
                super(message, cause: cause)
            end

        end

        private struct DownloadDisplayName

            getter name : String
            getter extension : String

            def initialize(@name : String, @extension : String)
            end

            def copy_with(name _name = @name, extension _extension = @extension)
                return self.class.new(name: _name, extension: _extension)
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

        end

        private class DownloadWriteError < Exception
        end

        @finishBootstrapSecurityMaps = false
        @removeCrossToolchain = false
        @bootstrapInstalledPaths = Array(String).new

        property information : Software::Information
        property mainSourceDirectoryName : String
        property buildDirectory : Bool
        property buildDirectoryNames : Hash(String,String)
        @additions = Array(Software::Information).new
        getter additionRequests = Array(String).new
        @additionsVerified = false

        def initialize(informationPath : String)
            @information = Software::Information.loadConfiguration(informationPath)
            @mainSourceDirectoryName = Default::SourcesDirectoryName
            @buildDirectory = false
            @buildDirectoryNames = { Default::MainBuildDirectoryEntry => "mainBuild" }
        end

        #Special function to improve performance (Internal use only)
        def changeFileModeNoChroot(path : String, mode : String)
            Core::Security.changeFileMode(path,mode)
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        #Special function to improve performance (Internal use only)
        def changeFileOwnerNoChroot(path : String, user : String, group : String)
            Core::Security.changeFileOwner(path,user,group)
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        def securityId : String
            return Core::Security::Default::Id.to_s
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        def recordCrossToolchainAsFullyBuilt
            Ism.systemInformation.setCrossToolchainFullyBuilt(true)
            @finishBootstrapSecurityMaps = true
            @removeCrossToolchain = File.realpath(Ism.settings.rootPath) != "/"
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        def recordHandleChroot
            Ism.systemInformation.setHandleChroot(true)
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        #Special function to improve performance (Internal use only)
        def workPathNoChroot : String
            return "#{Ism.settings.sourcesPath}#{@information.port}/#{@information.name}/#{@information.version}"
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        #Special function to improve performance (Internal use only)
        def sourcePathNoChroot : String
            return "#{workPathNoChroot}/#{@mainSourceDirectoryName}"
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        #Special function to improve performance (Internal use only)
        def buildPathNoChroot(entry = Default::MainBuildDirectoryEntry) : String
            return "#{sourcePathNoChroot}/#{@buildDirectory ? @buildDirectoryNames[entry] : ""}"
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        #Special function to improve performance (Internal use only)
        def stagingPathNoChroot : String
            return "#{Ism.settings.rootPath}#{@information.stagingPath}"
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        def workPath : String
            return Ism.targetSystemInformation.handleChroot ? "/#{ISM::Path::SourcesDirectory}#{@information.port}/#{@information.name}/#{@information.version}" : "#{Ism.settings.sourcesPath}#{@information.port}/#{@information.name}/#{@information.version}"
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        def sourcePath : String
            return "#{workPath}/#{@mainSourceDirectoryName}"
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        def buildPath(entry = Default::MainBuildDirectoryEntry) : String
            return "#{sourcePath}/#{@buildDirectory ? @buildDirectoryNames[entry] : ""}"
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        def stagingPath : String
            return Ism.targetSystemInformation.handleChroot ? "/#{@information.stagingPath}" : "#{Ism.settings.rootPath}#{@information.stagingPath}"
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        def dirRecursiveFiles(*, path : String) : Array(String)
            files = Array(String).new
            directories = [path]

            while parent = directories.pop?
                dirContent(path: parent, matchHidden: true).each do |entry|
                    physical = workspaceFile(path: entry, link: true)
                    info = File.info(physical, follow_symlinks: false)

                    if info.directory?
                        directories << entry
                    elsif info.file?
                        files << entry
                    end
                end
            end

            return files
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        def dirContent(path : String, matchHidden = false) : Array(String)
            checked = workspaceFile(path: path)

            if !Dir.exists?(checked)
                return Array(String).new
            end

            return Dir.children(checked).select { |entry| matchHidden || !entry.starts_with?('.') }.sort.map { |entry| File.join(path, entry) }
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        def prepareKernelSourcesInstallation
            staged = File.join(stagingPathNoChroot, Ism.settings.rootPath)
            makeDirectoryNoChroot(File.join(staged, KernelHeaders::Default::SourcesDirectory))
            if Ism.exportsKernelHeaders(@information)
                KernelHeaders.generate(Ism, "#{workPath}/Sources") do |output|
                    KernelHeaders.stage(output, File.join(staged, KernelHeaders::Default::IncludeDirectory))
                end
            end

            moveFileNoChroot(path: "#{workPathNoChroot}/Sources",
                             newPath: File.join(staged, KernelHeaders.sourceDirectory(@information)))

            rescue exception
                ISM::Error.report(exception, information.colouredFullVersionName)
        end

        # Loads the recorded requirements before the kernel is configured.
        # Example: read an explicit CONFIG_EXPERT=n saved by a package installer.
        def setupChrootPermissions
            ISM::Core::Notification.setupChrootPermissions

            root = File.realpath(Ism.settings.rootPath)

            if root == "/"
                raise ArgumentError.new(Default::ChrootOwnershipRequiresOfflineRoot)
            end

            mountGuard = Software::SecurityMetadata::MountGuard.new(root)

            unless mountGuard.allowsMetadata?(path: root)
                raise IO::Error.new(Software::SecurityMetadata::MountGuard::Default::ProtectedDestination % root)
            end

            mountGuard.reportSweepExclusions
            mountExclusions = mountGuard.sweepExclusions.map do |path|
                relativePath = ".#{path.lchop(root)}"
                pattern = relativePath.gsub(/[\\*?\[\]]/) { |character| "\\#{character}" }
                "-path #{Process.quote(pattern)} -prune -o"
            end.join(" ")

            # Keep workspace ownership and modes intact while preparing the system tree.
            setUpRoot = <<-COMMAND
            cd #{Process.quote(root)} && /usr/bin/find -P . #{mountExclusions} \
            -path ./#{ISM::Path::SourcesDirectory.rstrip('/')} -prune \
            -o -path ./#{ISM::Path::ToolsDirectory.rstrip('/')} -prune \
            -o -path ./#{ISM::Path::RuntimeDataDirectory.rstrip('/')} -prune \
            -o -path ./#{ISM::Path::TemporaryDirectory.rstrip('/')} -prune \
            -o -path ./#{ISM::Path::SettingsDirectory.rstrip('/')} -prune \
            -o -path ./#{ISM::Path::LogsDirectory.rstrip('/')} -prune \
            -o '(' ! -uid 0 -o ! -gid 0 ')' -exec /usr/bin/chown --no-dereference root:root -- {} +
            COMMAND

            process = Core::Security.runAsSuperUser do
                Ism.runSystemCommand(command: setUpRoot, viaChroot: false, asRoot: true)
            end

            if !process.success?
                ISM::Error.show(className: "ISM::Software #{information.colouredFullVersionName}",
                                functionName: "setupChrootPermissions",
                                errorTitle: ISM::Error::Default::ExecutionTitle,
                                error: ISM::Error::Default::ExecutionReason,
                                failedProcess: process)
            end
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        # Copy the resolver configuration after the virtual filesystems are ready.
        def prepareChrootNetwork
            ISM::Core::Notification.prepareChrootNetwork

            destination = File.join(Ism.settings.rootPath, "etc/resolv.conf")
            process = Ism.runSystemCommand(executable: "/usr/bin/cp",
                                           arguments: ["--dereference", "/etc/resolv.conf", destination],
                                           error: STDERR)

            if !process.success?
                raise IO::Error.new(Default::NetworkSetupFailure % process)
            end
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        # Keep successful mounts available to later tasks. Roll back only mounts created here.
        def prepareChrootFileSystem
            mounts = ChrootMounts.new(root: Ism.settings.rootPath)
            mounts.checkTargets

            ISM::Core::Security.unlockSystemAccess(commandLine: Ism)
            setupChrootPermissions
            applyBootstrapSecurityMaps(deferUnavailableAccounts: true)
            Ism.installationManager.not_nil!.request(Core::TaskChannel::Operation::RegisterInstalledShells)

            begin
                mounts.prepare
                prepareChrootNetwork
                ISM::Core::Security.lockSystemAccess(commandLine: Ism)
                completed = true
            ensure
                if !completed
                    mounts.rollback
                end
            end

            rescue exception
                ISM::Error.report(exception, information.colouredFullVersionName)
        end

        # Restores installed security metadata after the bootstrap ownership sweep.
        private def applyBootstrapSecurityMaps(deferUnavailableAccounts : Bool)
            Core::Notification.applyBootstrapSecurityMaps(deferUnavailableAccounts: deferUnavailableAccounts)
            Core::Security.runAsSuperUser do
                metadata = Software::SecurityMetadata.new(Ism, reportSkippedMounts: false)
                metadata.applyInstalledMaps(softwares: Ism.completedInstalledSoftwares,
                                            currentMap: @information.securityMap,
                                            currentPaths: @bootstrapInstalledPaths,
                                            deferUnavailableAccounts: deferUnavailableAccounts)
            end
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        def setup
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        def download
            ISM::Core::Notification.download(@information)

            @additionRequests.clear
            @additions.clear
            @additionsVerified = false
            cleanWorkDirectoryPath

            downloadSources
            downloadSourcesSha512
            downloadSourcesSignature
            downloadSourcesPublicKey

            rescue exception
                ISM::Error.report(exception, information.colouredFullVersionName)
        end

        # Download a signed port archive beside the main sources. For example,
        # downloadAddition(software: "@BaseLibraries-Main:Mpfr-4.2.2") pins one release.
        def downloadAddition(*, software : String)
            source = Ism.additionSource(request: software, owner: @information)
            name = source.archiveBaseName

            if !Default::AdditionName.matches?(name) || name == "." || name == ".." ||
               @additions.any? { |entry| entry.archiveBaseName == name }
                raise ArgumentError.new(Default::InvalidAddition % name)
            end

            key = source.sourcesPublicKeyLink
            Core::Notification.downloadAddition(archive: source.archiveName)
            downloadFile(link: source.sourcesLink, filename: name, fileExtensionName: source.archiveExtensionName)
            downloadFile(link: source.sourcesSha512Link, filename: source.archiveName, fileExtensionName: source.archiveSha512ExtensionName)
            downloadFile(link: source.sourcesSignatureLink, filename: source.archiveName, fileExtensionName: source.archiveSignatureExtensionName)
            downloadFile(link: key, filename: name, fileExtensionName: Default::PublicKeyExtensionName)

            @additionsVerified = false
            @additionRequests << software
            @additions << source
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        def downloadSources
            downloadFile(   @information.sourcesLink,
                            Default::SourcesArchiveBaseName,
                            Default::ArchiveExtensionName)

            rescue exception
                ISM::Error.report(exception, information.colouredFullVersionName)
        end

        def downloadSourcesSha512
            downloadFile(   @information.sourcesSha512Link,
                            Default::SourcesArchiveBaseName,
                            Default::ArchiveSha512ExtensionName)

            rescue exception
                ISM::Error.report(exception, information.colouredFullVersionName)
        end

        def downloadSourcesSignature
            downloadFile(   @information.sourcesSignatureLink,
                            Default::SourcesArchiveBaseName,
                            Default::ArchiveSignatureExtensionName)

            rescue exception
                ISM::Error.report(exception, information.colouredFullVersionName)
        end

        def downloadSourcesPublicKey
            downloadFile(   @information.sourcesPublicKeyLink,
                            Default::SourcesPublicKeyBaseFileName,
                            Default::PublicKeyExtensionName)

            rescue exception
                ISM::Error.report(exception,
                                  software: information.colouredFullVersionName,
                                  message: exception.message || ISM::Software::Default::CouldNotLoadTheAcceptedSourcePublicKeyText)
        end


        # Downloads into a temporary file and publishes it only after a complete response.
        # Example: a failed Sources.tar.xz transfer leaves any existing archive in place.
        def downloadFile(link : String, filename : String, fileExtensionName : String)
            source = downloadSourceUri(link: link)
            fileName = "#{filename}#{fileExtensionName}"
            displayName = DownloadDisplayName.new(name: filename, extension: fileExtensionName)
            directory = workPathNoChroot
            filePath = File.join(directory, fileName)
            temporaryFile = File.tempfile(".#{CommandLine::Default::Name}-download-", ".part", dir: directory)

            begin
                downloadedFrom = downloadWithRetries(source: source, destination: temporaryFile, displayName: displayName)
                temporaryFile.flush
                downloadedBytes = temporaryFile.size.to_u64
                temporaryFile.close
                File.rename(temporaryFile.path, filePath)
                showDownloadProgress(displayName: displayName, uri: downloadedFrom, total: downloadedBytes, complete: true)
            ensure
                begin
                    temporaryFile.close
                ensure
                    File.delete?(temporaryFile.path)
                end
            end

            rescue exception
                reason = exception.message || exception.class.name

                ISM::Error.show(className: "ISM::Software #{information.colouredFullVersionName}",
                                functionName: "downloadFile",
                                errorTitle: ISM::Software::Default::DownloadFailedText,
                                error: (ISM::Software::Default::CouldNotDownloadReasonText % {filename, fileExtensionName, reason}),
                                exception: exception)
        end

        # Parses the original URL, retaining ISM's support for hostnames without a scheme.
        # Example: mirror.example/sources.tar.xz is treated as an HTTP URL.
        private def downloadSourceUri(link : String) : URI
            source = URI.parse(link)

            if !source.host && !link.includes?("://")
                source = URI.parse("http://#{link}")
            end

            validateDownloadUri(uri: source)
            return source
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        # Restricts requests and redirects to the protocols handled by HTTP::Client.
        # Example: a redirect to file:///tmp/archive is rejected.
        private def validateDownloadUri(uri : URI)
            host = uri.host

            if !host || host.empty? || !{"http", "https"}.includes?(uri.scheme)
                raise ArgumentError.new(ISM::Software::Default::ExpectedAnHttpOrHttpsDownloadUrlText)
            end
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        # Retries temporary failures, starting each attempt with an empty staging file.
        # Example: a dropped connection never leaves bytes in the next attempt.
        private def downloadWithRetries(source : URI, destination : File, displayName : DownloadDisplayName) : URI
            attempt = 1

            loop do
                destination.truncate(0)
                destination.rewind

                begin
                    return followDownloadRedirects(source: source, destination: destination, displayName: displayName)
                rescue exception : RetryableDownloadError
                    if attempt == Default::DownloadAttempts
                        raise IO::Error.new((ISM::Software::Default::DownloadFailedAfterAttemptsText % {attempt, exception.message}), cause: exception)
                    end

                    delay = Math.max(attempt.seconds, exception.retryAfter)
                    puts (ISM::Software::Default::DownloadRetryNotice % {attempt, Default::DownloadAttempts, exception.message, delay.total_seconds.to_i})
                    sleep(delay)
                    attempt += 1
                end
            end
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        # Follows a limited chain of redirects and detects loops.
        # Example: /latest can redirect to /releases/archive.tar.xz on the same host.
        private def followDownloadRedirects(source : URI, destination : File, displayName : DownloadDisplayName) : URI
            uri = source
            visited = Set(Tuple(String?, String?, Int32?, String)).new

            redirectCount = 0

            loop do
                visitKey = {uri.scheme, uri.host, uri.port, uri.request_target}

                if !visited.add?(visitKey)
                    raise ArgumentError.new((ISM::Software::Default::DownloadRedirectLoopAtText % {downloadLocation(uri: uri)}))
                end

                redirected = fetchDownloadResponse(uri: uri, destination: destination, displayName: displayName)

                if !redirected
                    return uri
                end

                if redirectCount == Default::DownloadRedirectLimit
                    raise ArgumentError.new((ISM::Software::Default::DownloadExceededRedirectsText % {Default::DownloadRedirectLimit}))
                end

                uri = redirected
                redirectCount += 1
            end
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        # Opens one request with connection and inactivity limits.
        # Example: a mirror that stops sending data raises a retryable error.
        private def fetchDownloadResponse(uri : URI, destination : File, displayName : DownloadDisplayName) : URI?
            verificationCode = Pointer(Int32).malloc(1, 0)

            HTTP::Client.new(uri) do |client|
                tlsContext = client.tls?

                if tlsContext
                    recordDownloadTlsVerification(context: tlsContext, verificationCode: verificationCode)
                end

                client.connect_timeout = Default::DownloadConnectTimeout
                client.read_timeout = Default::DownloadReadTimeout
                client.write_timeout = Default::DownloadConnectTimeout

                if (user = uri.user) && (password = uri.password)
                    client.basic_auth(user, password)
                end

                headers = HTTP::Headers{"Connection" => "close"}

                client.get(uri.request_target, headers: headers) do |response|
                    return handleDownloadResponse(uri: uri, response: response, destination: destination, displayName: displayName)
                end
            end

            rescue exception : OpenSSL::SSL::Error
                if verificationCode && verificationCode.value != 0
                    reason = String.new(LibCrypto.x509_verify_cert_error_string(LibC::Long.new(verificationCode.value)))
                    raise IO::Error.new((ISM::Software::Default::TlsCertificateVerificationFailedAtText % {downloadLocation(uri: uri), reason}), cause: exception)
                end

                raise IO::Error.new((ISM::Software::Default::TlsErrorAtText % {downloadLocation(uri: uri), exception.message}), cause: exception)
            rescue exception : IO::Error
                raise RetryableDownloadError.new((ISM::Software::Default::NetworkErrorAtText % {downloadLocation(uri: uri), exception.message}), cause: exception)
        end

        # Records the result of OpenSSL's normal verification for this download.
        # Example: an expired certificate keeps failing verification and reports why.
        private def recordDownloadTlsVerification(context : OpenSSL::SSL::Context::Client, verificationCode : Int32*)
            LibSSL.ssl_ctx_set_cert_verify_callback(context.to_unsafe, ->(store : LibCrypto::X509_STORE_CTX, data : Void*) {
                begin
                    result = LibCrypto.x509_verify_cert(store)
                    data.as(Int32*).value = LibCrypto.x509_store_ctx_get_error(store)
                    result
                rescue
                    ISM::Error::Default::VerificationRejected
                end
            }, verificationCode.as(Void*))
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        # Accepts complete responses, handles redirects and classifies HTTP failures.
        # Example: HTTP 503 retries while HTTP 404 fails immediately.
        private def handleDownloadResponse(uri : URI, response : HTTP::Client::Response,
                                           destination : File, displayName : DownloadDisplayName) : URI?
            statusCode = response.status_code

            if statusCode == 200
                streamDownloadBody(uri: uri, response: response, destination: destination, displayName: displayName)
                return nil
            end

            if Default::DownloadRedirectStatuses.includes?(response.status)
                location = response.headers["Location"]?.try { |value| value.strip }

                if !location || location.empty?
                    raise ArgumentError.new((ISM::Software::Default::HttpAtSentNoRedirectLocationText % {statusCode, downloadLocation(uri: uri)}))
                end

                redirected = uri.resolve(location)
                validateDownloadUri(uri: redirected)
                return redirected
            end

            message = "HTTP #{statusCode} at #{downloadLocation(uri: uri)}"

            if Default::DownloadRetryStatuses.includes?(response.status)
                retryAfter = response.headers["Retry-After"]?.try { |value| value.to_i? } || 0
                delay = retryAfter.clamp(0, Default::DownloadRetryDelayLimit).seconds
                raise RetryableDownloadError.new(message, retryAfter: delay)
            end

            raise ArgumentError.new(message)
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        # Streams the body and verifies its advertised length when available.
        # Example: a connection closed halfway through a fixed-length body is retryable.
        private def streamDownloadBody(uri : URI, response : HTTP::Client::Response,
                                       destination : File, displayName : DownloadDisplayName)
            buffer = Bytes.new(65_536)
            length = downloadContentLength(response: response)
            total = 0_u64
            lastReportBytes = 0_u64
            lastReportTime = Time.instant

            while (count = response.body_io.read(buffer)) > 0
                writeDownloadChunk(destination: destination, chunk: buffer[0, count])
                total += count.to_u64
                now = Time.instant

                if now - lastReportTime >= 1.second
                    speed = ((total - lastReportBytes) / (now - lastReportTime).total_seconds).to_i64
                    showDownloadProgress(displayName: displayName, uri: uri, total: total, length: length, speed: speed)
                    lastReportBytes = total
                    lastReportTime = now
                end
            end

            if length && total != length
                raise RetryableDownloadError.new((ISM::Software::Default::IncompleteResponseFromReceivedOfBytesText % {downloadLocation(uri: uri), total, length}))
            end
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        # Writes a chunk without treating a filesystem failure as a network retry.
        # Example: a full disk aborts immediately.
        private def writeDownloadChunk(destination : File, chunk : Bytes)
            destination.write(chunk)

            rescue exception : IO::Error
                raise DownloadWriteError.new((ISM::Software::Default::CannotWriteText % {destination.path, exception.message}), cause: exception)
        end

        # Reads Content-Length only when it describes the body delivered by the client.
        # Example: a chunked response accepts unknown-length progress.
        private def downloadContentLength(response : HTTP::Client::Response) : UInt64?
            if !response.headers.has_key?("Transfer-Encoding")
                return response.headers["Content-Length"]?.try { |value| value.to_u64? }
            end

            return nil
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        # Redraws the progress line using the terminal size at the time of the update.
        # Example: narrowing the terminal removes the mirror address first.
        private def showDownloadProgress(displayName : DownloadDisplayName, uri : URI, total : UInt64,
                                         length : UInt64? = nil, speed : Int64? = nil, complete = false)
            redraw = Core::Terminal.supportsAnimation || Core::Terminal.forwardedProgress

            if !redraw && !complete
                return
            end

            progress = downloadProgressLabel(total: total, length: length, complete: complete)
            line = formatDownloadProgress(displayName: displayName, location: downloadLocation(uri: uri),
                                          size: total.humanize_bytes(unit_separator: " "), progress: progress,
                                          speed: speed, columns: downloadTerminalColumns)
            if redraw
                STDOUT.print("\r\e[2K")
            end

            STDOUT.print(line)

            if complete
                STDOUT.puts
            end

            STDOUT.flush
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        # Measures the controlling terminal even when the task's stdout is captured.
        # Example: a task in a 60-column terminal still gets 60 through /dev/tty.
        private def downloadTerminalColumns : Int32
            return Core::Terminal.terminalSize.first
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        # Prioritizes progress and size, then fits the name and address before adding colour.
        # Example: a narrow terminal keeps the percentage even when the address cannot fit.
        private def formatDownloadProgress(displayName : DownloadDisplayName, location : String,
                                           size : String, progress : String, speed : Int64?,
                                           columns : Int32) : String
            width = Math.max(columns - 1, 1)
            name = cleanDownloadLabel(text: displayName.name)
            extension = cleanDownloadLabel(text: displayName.extension)
            address = cleanDownloadLabel(text: location)
            detailsWidth = size.size + progress.size + 4
            indentation = ""
            tabWidth = 8

            # Leave room for the progress details before restoring the original tab.
            if width > detailsWidth + tabWidth + 3
                indentation = "\t"
                width -= tabWidth
            end
            rate = ""

            if speed
                rate = "#{speed.humanize_bytes(unit_separator: " ")}/s"
            end

            if !rate.empty? && detailsWidth + rate.size + 6 >= width
                rate = ""
            end

            if detailsWidth + 3 >= width
                return truncateDownloadLabel(text: progress, width: width).colorize(ISM::Core::Colour::Default::Green).to_s
            end

            labelWidth = width - detailsWidth - 3

            if !rate.empty?
                labelWidth -= rate.size + 3
            end

            nameWidth = Core::Terminal.displayWidth(text: name) + Core::Terminal.displayWidth(text: extension)
            addressWidth = labelWidth - nameWidth - 3
            paintedName = formatDownloadName(name: name, extension: extension, width: labelWidth)
            marker = "| ".colorize(ISM::Core::Colour::Default::Green)
            status = progress.colorize(ISM::Core::Colour::Default::Green)
            text = String::Builder.new
            text << indentation << marker << paintedName << " [" << size << ", " << status << ']'

            if !rate.empty?
                openingBrace = "{".colorize(ISM::Core::Colour::Default::Green)
                closingBrace = "}".colorize(ISM::Core::Colour::Default::Green)
                text << ' ' << openingBrace << rate << closingBrace
            end

            if addressWidth >= 8 && !address.empty?
                shownAddress = truncateDownloadLabel(text: address, width: addressWidth)
                text << " (" << shownAddress.colorize(ISM::Core::Colour::Default::Magenta) << ')'
            end

            return text.to_s
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        # Keeps the original extension colour when space allows the extension to fit.
        # Example: Sources.tar.xz can shorten to S….tar.xz.
        private def formatDownloadName(name : String, extension : String, width : Int32) : String
            extensionWidth = Core::Terminal.displayWidth(text: extension)

            if extensionWidth + 2 <= width
                shownName = truncateDownloadLabel(text: name, width: width - extensionWidth)
                return "#{shownName}#{extension.colorize(ISM::Core::Colour::Default::FileExtension)}"
            end

            return truncateDownloadLabel(text: "#{name}#{extension}", width: width)
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        # Replaces characters that could move the cursor inside the progress line.
        # Example: a tab in a filename becomes a space.
        private def cleanDownloadLabel(text : String) : String
            String.build do |output|
                text.each_char do |character|
                    if character.control?
                        output << ' '
                    else
                        output << character
                    end
                end
            end
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        # Reserve one column for the truncation marker, keeping whole characters.
        private def truncateDownloadLabel(text : String, width : Int32) : String
            if Core::Terminal.displayWidth(text: text) <= width
                return text
            end

            if width <= 0
                return ""
            end

            return "#{Core::Terminal.fit(text: text, width: width - 1)}#{Core::Terminal::Default::Ellipsis}"
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        # Keeps in-progress transfers below 100% until the destination has been replaced.
        # Example: 50 of 200 bytes is 25%, even when the output is captured.
        private def downloadProgressLabel(total : UInt64, length : UInt64?, complete : Bool) : String
            if complete
                return "100%"
            end

            if length && length > 0
                percentage = (total.to_u128 * 100 // length).clamp(0, 99)
                return "#{percentage}%"
            end

            return ISM::Software::Default::SizeUnknownText
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        # Shows the remote host and path without URL credentials or query parameters.
        # Example: a signed mirror URL is reported as mirror.example/archive.tar.xz.
        private def downloadLocation(uri : URI) : String
            return "#{uri.host}#{uri.path}"
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        def getFileContent(filePath : String) : String
            content = File.read(filePath)

            return content

            rescue exception
                ISM::Error.report(exception, information.colouredFullVersionName)
        end

        def check
            ISM::Core::Notification.check(@information)

            checkSourcesAuthenticity

            rescue exception
                ISM::Error.report(exception, information.colouredFullVersionName)
        end

        def checkSourcesIntegrity
            ISM::Core::Notification.checkIntegrity

            checkSourcesSha512

            @additions.each do |source|
                Core::Notification.checkIntegrityFile(source.archiveName)
                checkIntegrity(archive: File.join(workPathNoChroot, source.archiveName),
                               sha512: getFileContent(File.join(workPathNoChroot, source.archiveSha512Name)).strip)
            end

            rescue exception
                ISM::Error.report(exception, information.colouredFullVersionName)
        end

        def checkSourcesAuthenticity
            ISM::Core::Notification.checkAuthenticity

            @additionsVerified = false
            checkSourcesSignature

            # checkAuthenticity verifies the signed checksum and hashes the archive.
            @additions.each do |source|
                Core::Notification.checkAuthenticityFile(source.archiveName)
                checkAuthenticity(  archive:          File.join(workPathNoChroot, source.archiveName),
                                    archiveSha512:    File.join(workPathNoChroot, source.archiveSha512Name),
                                    archiveSignature: File.join(workPathNoChroot, source.archiveSignatureName),
                                    publicSignature:  File.join(workPathNoChroot, "#{source.archiveBaseName}#{Default::PublicKeyExtensionName}"))
            end
            @additionsVerified = true

            rescue exception
                ISM::Error.report(exception, information.colouredFullVersionName)
        end

        def checkSourcesSha512
            ISM::Core::Notification.checkIntegrityFile("#{Default::SourcesArchiveName}")

            checkIntegrity( archive:    "#{workPathNoChroot}/#{Default::SourcesArchiveName}",
                            sha512:     getFileContent("#{workPathNoChroot}/#{Default::SourcesSha512ArchiveName}").strip)

            rescue exception
                ISM::Error.report(exception, information.colouredFullVersionName)
        end

        def checkSourcesSignature
            ISM::Core::Notification.checkAuthenticityFile("#{Default::SourcesArchiveName}")

            checkAuthenticity(  archive:            "#{workPathNoChroot}/#{Default::SourcesArchiveName}",
                                archiveSha512:      "#{workPathNoChroot}/#{Default::SourcesSha512ArchiveName}",
                                archiveSignature:   "#{workPathNoChroot}/#{Default::SourcesSignatureArchiveName}",
                                publicSignature:    "#{workPathNoChroot}/#{Default::SourcesPublicKeyFileName}")

            rescue exception
                ISM::Error.report(exception, information.colouredFullVersionName)
        end

        def checkIntegrity(archive : String, sha512 : String)
            digest = Digest::SHA512.new
            digest.file(archive)
            archiveSha512 = digest.hexfinal

            if archiveSha512 != sha512
                ISM::Error.show(className: "ISM::Software #{information.colouredFullVersionName}",
                                functionName: "checkIntegrity",
                                errorTitle: ISM::Software::Default::ChecksumVerificationFailedText,
                                error: ISM::Software::Default::Sha512ChecksumMismatchForThisFileText)
            end

            rescue exception
                ISM::Error.report(exception, information.colouredFullVersionName)
        end

        def checkAuthenticity(archive : String, archiveSignature : String, publicSignature : String, archiveSha512 : String = "#{archive}.sha512")
            # Verify and compare the same checksum bytes even if the downloaded file is replaced.
            checksum = File.open(archiveSha512) do |file|
                content = file.read_string(129)

                if !content.matches?(/\A[0-9a-f]{128}\n\z/) || !file.read_byte.nil?
                    raise ArgumentError.new((ISM::Software::Default::InvalidSha512ChecksumFileText % {archiveSha512}))
                end
                content
            end

            temporaryFile = File.tempfile("ism-checksum-", ".sha512")

            begin
                temporaryFile.print(checksum)
                temporaryFile.close
                requestedCommands = Process.quote(["openssl", "pkeyutl", "-verify", "-rawin", "-pubin",
                                                   "-inkey", publicSignature, "-sigfile", archiveSignature,
                                                   "-in", temporaryFile.path])
                process = Ism.runSystemCommand(command: requestedCommands,
                                                quiet: true,
                                                viaChroot: false)
            ensure
                begin
                    temporaryFile.close
                ensure
                    File.delete?(temporaryFile.path)
                end
            end

            if !process.success?
                ISM::Error.show(className: "ISM::Software #{information.colouredFullVersionName}",
                                functionName: "checkAuthenticity",
                                errorTitle: ISM::Software::Default::SignatureVerificationFailedText,
                                error: ISM::Software::Default::TheChecksumSignatureCouldNotBeVerifiedWithText,
                                failedProcess: process)
            end

            ISM::Core::Notification.checkIntegrityFile(File.basename(archive))
            checkIntegrity(archive: archive, sha512: checksum.chomp)
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        def extract
            ISM::Core::Notification.extract(@information)

            if !@additions.empty? && !@additionsVerified
                raise IO::Error.new(Default::UnverifiedAddition)
            end

            extractSources

            if !@additions.empty?
                extractAdditions
            end

            rescue exception
                ISM::Error.report(exception, information.colouredFullVersionName)
        end

        def extractSources
            extractArchive("#{workPathNoChroot}/#{Default::SourcesArchiveName}", workPathNoChroot)
            moveFileNoChroot("#{workPathNoChroot}/#{@information.versionName}","#{workPathNoChroot}/#{Default::SourcesDirectoryName}")

            rescue exception
                ISM::Error.report(exception, information.colouredFullVersionName)
        end

        # Unpack each archive separately. Only its versioned directory can enter
        # the workspace. The installer decides where to move it during prepare.
        private def extractAdditions
            Core::Notification.extractAdditions

            @additions.each do |source|
                directory = File.join(workPathNoChroot, source.versionName)
                temporary = File.join(workPathNoChroot, "#{Default::InstallationFilePrefix}#{Random::Secure.hex(16)}")
                Dir.mkdir(temporary, 0o700)

                begin
                    extractArchive(archivePath: File.join(workPathNoChroot, source.archiveName), destinationPath: temporary)
                    extracted = File.join(temporary, source.versionName)

                    if Dir.children(temporary) != [source.versionName] || File.symlink?(extracted) || !Dir.exists?(extracted) ||
                       File.exists?(directory) || File.symlink?(directory)
                        raise IO::Error.new(Default::MissingAdditionDirectory % source.versionName)
                    end

                    File.rename(extracted, directory)
                ensure
                    FileUtils.rm_rf(temporary)
                end
            end
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        def extractArchive(archivePath : String, destinationPath = workPathNoChroot)
            requestedCommands = Process.quote(["tar", "-xf", archivePath, "-C", destinationPath])
            process = Ism.runSystemCommand(command: requestedCommands, viaChroot: false, quiet: true)

            if !process.success?
                ISM::Error.show(className: "ISM::Software #{information.colouredFullVersionName}",
                                functionName: "extractArchive",
                                errorTitle: ISM::Error::Default::ExecutionTitle,
                                error: ISM::Error::Default::ExecutionReason,
                                failedProcess: process)
            end
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end
        
        # Validate every pair before modifying the source, then record only successful applications.
        # Example: the same release can have a different selection in Pass1.
        def patch
            ISM::Core::Notification.patch(@information)
            entries = PatchInformation.plan(software: @information)
            @information.appliedPatches.clear

            entries.each do |entry|
                applyPatch(entry: entry)
                @information.appliedPatches << entry.record

                if entry.local
                    title = entry.information.title.each_char.first(72).join
                    Core::InstallationOutput.signalTaskNotification(event: "#{Core::InstallationOutput::Default::LocalPatchEvent}#{title}")
                end
            end

            SourceVerification.verify(root: sourcePathNoChroot, entries: entries, records: @information.appliedPatches)
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        # Feed verified bytes directly to patch. No filename is interpreted by a shell.
        private def applyPatch(entry : PatchInformation::Entry)
            Core::Notification.applyingPatch(entry: entry)
            process = Ism.runSystemCommand(executable: "patch",
                                           arguments: ["--batch", "--forward", "-p#{entry.information.stripLevel}"],
                                           path: sourcePathNoChroot,
                                           input: IO::Memory.new(entry.content),
                                           quiet: true)

            if !process.success?
                raise IO::Error.new(PatchInformation::Default::Failed % entry.information.id)
            end
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        def prepare
            ISM::Core::Notification.prepare(@information)

            #Generate all build directories
            @buildDirectoryNames.keys.each do |key|
                if !Dir.exists?(buildPathNoChroot(key))
                    makeDirectoryNoChroot(buildPathNoChroot(key))
                end
            end

            rescue exception
                ISM::Error.report(exception, information.colouredFullVersionName)
        end

        #Special function to improve performance (Internal use only)
        def copyFileNoChroot(path : String, targetPath : String)
            FileUtils.cp(path, targetPath)

            rescue exception
                ISM::Error.report(exception, information.colouredFullVersionName)
        end

        #Special function to improve performance (Internal use only)
        def copyDirectoryNoChroot(path : String, targetPath : String)
            FileUtils.cp_r(path, targetPath)

            rescue exception
                ISM::Error.report(exception, information.colouredFullVersionName)
        end

        #Special function to improve performance (Internal use only)
        def deleteFileNoChroot(path : String)
            FileUtils.rm(path)

            rescue exception
                ISM::Error.report(exception, information.colouredFullVersionName)
        end

        #Special function to improve performance (Internal use only)
        def moveFileNoChroot(path : String, newPath : String)
            FileUtils.mv(path, newPath)

            rescue exception
                ISM::Error.report(exception, information.colouredFullVersionName)
        end

        #Special function to improve performance (Internal use only)
        def makeDirectoryNoChroot(path : String)
            FileUtils.mkdir_p(path)

            rescue exception
                ISM::Error.report(exception, information.colouredFullVersionName)
        end

        #Special function to improve performance (Internal use only)
        def deleteDirectoryNoChroot(path : String)
            FileUtils.rm_r(path)

            rescue exception
                ISM::Error.report(exception, information.colouredFullVersionName)
        end

        def addMissingFileContent(path : String, data : String)
            file = workspaceFile(path: path)

            if !File.exists?(file) || !SourceVerification.read(root: File.dirname(file), path: File.basename(file)).includes?(data)
                appendToFile(path: path, data: data)
            end
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        def replaceFileText(path : String, text : String, newText : String)
            rewriteLines(path: path) { |line, index| line.gsub(text) { newText } }
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        def replaceMatchingFileLine(path : String, text : String, newLine : String)
            rewriteLines(path: path) do |line, index|
                if line.includes?(text)
                    newLine + "\n"
                else
                    line
                end
            end
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        def replaceFileTextAtLine(path : String, text : String, newText : String,lineNumber : UInt64)
            rewriteLines(path: path) do |line, index|
                if index == lineNumber
                    line.sub(text) { newText }
                else
                    line
                end
            end
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        def deleteFileLine(path : String, lineNumber : UInt64)
            rewriteLines(path: path) do |line, index|
                if index == lineNumber
                    String.new
                else
                    line
                end
            end
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        def writeFile(path : String, data : String)
            command = Default::Write % {Process.quote(data), fileArgument(path: path)}
            process = Ism.runSystemCommand(command: command, installerOutput: true)

            if !process.success?
                raise IO::Error.new(Default::Unexpected % path)
            end
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        def appendToFile(path : String, data : String)
            requestedCommands = "printf '%s\\n' #{Process.quote(data)} >> #{fileArgument(path: path)}"
            process = Ism.runSystemCommand(command: requestedCommands, installerOutput: true)

            if !process.success?
                raise IO::Error.new("Failed to append data to #{path}: #{process}")
            end

            rescue exception
                ISM::Error.report(exception, information.colouredFullVersionName)
        end

        def appendFromFile(path : String, fromPath : String)
            command = "cat -- #{fileArgument(path: fromPath)} >> #{fileArgument(path: path)}"
            process = Ism.runSystemCommand(command: command, installerOutput: true)

            if !process.success?
                raise IO::Error.new(Default::Unexpected % path)
            end
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        def replaceTextInFiles(path : String, filename : String, text : String, newText : String)
            dirRecursiveFiles(path: path).each do |file|
                if File.basename(file) == filename
                    replaceFileText(path: file, text: text, newText: newText)
                end
            end
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        def deleteMatchingFiles(path : String, extensions = Array(String).new)
            dirRecursiveFiles(path: path).each do |file|
                if extensions.includes?(File.extname(file).lchop('.'))
                    deleteFile(path: file)
                end
            end
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        def createSymlink(target : String, path : String, type : Symbol)
            if path != "#{rootPath}#{Default::LoaderLink}" || Default::RootLinks[name]? != target || !passEnabled
                workspaceFile(path: path, link: true)
            end

            if type == :hardLink
                workspaceFile(path: target)
            end

            command = String.new

            case type
            when :hardLink
                command = "ln"
            when :symbolicLink
                command = "ln -s"
            when :symbolicLinkByOverwrite
                symlinkRealPath = (Ism.targetSystemInformation.handleChroot ? "#{Ism.settings.rootPath}/#{path}" : "/#{path}")

                if File.symlink?(symlinkRealPath)
                    deleteFileNoChroot(symlinkRealPath)
                end

                command = "ln -sf"
            else
                ISM::Error.show(className: "ISM::Software #{information.colouredFullVersionName}",
                                functionName: "createSymlink",
                                errorTitle: "Unknown link type",
                                error: "The requested link type does not exist")
            end

            requestedCommands = "#{command} -- #{Process.quote(target)} #{Process.quote(path)}"

            process = Ism.runSystemCommand(command: requestedCommands, installerOutput: true)

            if !process.success?
                ISM::Error.show(className: "ISM::Software #{information.colouredFullVersionName}",
                                functionName: "createSymlink",
                                errorTitle: ISM::Error::Default::ExecutionTitle,
                                error: ISM::Error::Default::ExecutionReason,
                                failedProcess: process)
            end
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        def createFile(path : String)
            requestedCommands = "touch -- #{fileArgument(path: path)}"

            process = Ism.runSystemCommand(command: requestedCommands, installerOutput: true)

            if !process.success?
                ISM::Error.show(className: "ISM::Software #{information.colouredFullVersionName}",
                                functionName: "createFile",
                                errorTitle: ISM::Error::Default::ExecutionTitle,
                                error: ISM::Error::Default::ExecutionReason,
                                failedProcess: process)
            end
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        def copyFile(path : String, targetPath : String)
            requestedCommands = "cp -- #{fileArgument(path: path, pattern: true)} #{fileArgument(path: targetPath)}"

            process = Ism.runSystemCommand(command: requestedCommands, installerOutput: true)

            if !process.success?
                ISM::Error.show(className: "ISM::Software #{information.colouredFullVersionName}",
                                functionName: "copyFile",
                                errorTitle: ISM::Error::Default::ExecutionTitle,
                                error: ISM::Error::Default::ExecutionReason,
                                failedProcess: process)
            end
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        def copyDirectory(path : String, targetPath : String)
            requestedCommands = "cp -r -- #{fileArgument(path: path, pattern: true)} #{fileArgument(path: targetPath)}"

            process = Ism.runSystemCommand(command: requestedCommands, installerOutput: true)

            if !process.success?
                ISM::Error.show(className: "ISM::Software #{information.colouredFullVersionName}",
                                functionName: "copyDirectory",
                                errorTitle: ISM::Error::Default::ExecutionTitle,
                                error: ISM::Error::Default::ExecutionReason,
                                failedProcess: process)
            end
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        def moveFile(path : String, newPath : String)
            requestedCommands = "mv -- #{fileArgument(path: path, link: true, pattern: true)} #{fileArgument(path: newPath)}"

            process = Ism.runSystemCommand(command: requestedCommands, installerOutput: true)

            if !process.success?
                ISM::Error.show(className: "ISM::Software #{information.colouredFullVersionName}",
                                functionName: "moveFile",
                                errorTitle: ISM::Error::Default::ExecutionTitle,
                                error: ISM::Error::Default::ExecutionReason,
                                failedProcess: process)
            end
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        def createDirectory(path : String)
            requestedCommands = "mkdir -p -- #{fileArgument(path: path)}"

            process = Ism.runSystemCommand(command: requestedCommands, installerOutput: true)

            if !process.success?
                ISM::Error.show(className: "ISM::Software #{information.colouredFullVersionName}",
                                functionName: "createDirectory",
                                errorTitle: ISM::Error::Default::ExecutionTitle,
                                error: ISM::Error::Default::ExecutionReason,
                                failedProcess: process)
            end
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        def deleteDirectory(path : String)
            requestedCommands = "rm -r -- #{fileArgument(path: path, link: true)}"

            process = Ism.runSystemCommand(command: requestedCommands, installerOutput: true)

            if !process.success?
                ISM::Error.show(className: "ISM::Software #{information.colouredFullVersionName}",
                                functionName: "deleteDirectory",
                                errorTitle: ISM::Error::Default::ExecutionTitle,
                                error: ISM::Error::Default::ExecutionReason,
                                failedProcess: process)
            end
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        def deleteFile(path : String)
            requestedCommands = "rm -- #{fileArgument(path: path, link: true, pattern: true)}"

            process = Ism.runSystemCommand(command: requestedCommands, installerOutput: true)

            if !process.success?
                ISM::Error.show(className: "ISM::Software #{information.colouredFullVersionName}",
                                functionName: "deleteFile",
                                errorTitle: ISM::Error::Default::ExecutionTitle,
                                error: ISM::Error::Default::ExecutionReason,
                                failedProcess: process)
            end
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end



        private def runFile(file : String, arguments = String.new, path = String.new, environment = Hash(String, String).new)
            Ism.runFile(file: file, arguments: arguments, path: path, environment: environment, installerOutput: true)
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        def runTarCommand(arguments = String.new, path = String.new)
            requestedCommands = "tar #{arguments}"

            requestedCommands = checkedCommand(command: requestedCommands, path: path, api: {{@def.name.stringify}})
            process = Ism.runSystemCommand(command: requestedCommands, path: path, installerOutput: true)

            if !process.success?
                ISM::Error.show(className: "ISM::Software #{information.colouredFullVersionName}",
                                functionName: "runTarCommand",
                                errorTitle: ISM::Error::Default::ExecutionTitle,
                                error: ISM::Error::Default::ExecutionReason,
                                failedProcess: process)
            end
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        def get(*, variable : String) : String
            return Ism.getResolvedBuildVariable(variable: variable)
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        def runPythonCommand(arguments = String.new, path = String.new, environment = Hash(String, String).new, version = String.new)
            Ism.buildSeries = version
            executable = Ism.getResolvedBuildVariable(variable: "PYTHON", explicit: environment)
            requestedCommands = ISM::Software::Default::PythonCommandFormat % {Process.quote(executable), arguments}

            requestedCommands = checkedCommand(command: requestedCommands, path: path, api: {{@def.name.stringify}})
            process = Ism.runSystemCommand(command: requestedCommands, path: path, environment: environment, installerOutput: true)

            if !process.success?
                ISM::Error.show(className: "ISM::Software #{information.colouredFullVersionName}",
                                functionName: "runPythonCommand",
                                errorTitle: ISM::Error::Default::ExecutionTitle,
                                error: ISM::Error::Default::ExecutionReason,
                                failedProcess: process)
            end
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        ensure
            Ism.buildSeries = String.new
        end

        def runPipCommand(arguments = String.new, path = String.new, environment = Hash(String, String).new, version = String.new)
            Ism.buildSeries = version
            executable = Ism.getResolvedBuildVariable(variable: "PYTHON", explicit: environment)
            requestedCommands = ISM::Software::Default::PythonPipCommandFormat % {Process.quote(executable), arguments}

            requestedCommands = checkedCommand(command: requestedCommands, path: path, api: {{@def.name.stringify}})
            process = Ism.runSystemCommand(command: requestedCommands, path: path, environment: environment, installerOutput: true)

            if !process.success?
                ISM::Error.show(className: "ISM::Software #{information.colouredFullVersionName}",
                                functionName: "runPipCommand",
                                errorTitle: ISM::Error::Default::ExecutionTitle,
                                error: ISM::Error::Default::ExecutionReason,
                                failedProcess: process)
            end
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        ensure
            Ism.buildSeries = String.new
        end

        def runCrystalCommand(arguments = String.new, path = String.new, environment = Hash(String, String).new)
            environment = environment.merge({Default::Worker => Ism.settings.makeOptions[2..-1]})
            requestedCommands = "crystal #{arguments}"

            requestedCommands = checkedCommand(command: requestedCommands, path: path, api: {{@def.name.stringify}})
            process = Ism.runSystemCommand(command: requestedCommands, path: path, environment: environment, installerOutput: true)

            if !process.success?
                ISM::Error.show(className: "ISM::Software #{information.colouredFullVersionName}",
                                functionName: "runCrystalCommand",
                                errorTitle: ISM::Error::Default::ExecutionTitle,
                                error: ISM::Error::Default::ExecutionReason,
                                failedProcess: process)
            end
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        def runCmakeCommand(arguments = String.new, path = String.new, environment = Hash(String, String).new)

            environment = Ism.commandEnvironment(explicit: environment)

            executable = Ism.getResolvedBuildVariable(variable: "CMAKE", explicit: environment)
            requestedCommands = "#{Process.quote(executable)} #{arguments}"

            requestedCommands = checkedCommand(command: requestedCommands, path: path, api: {{@def.name.stringify}})
            process = Ism.runSystemCommand(command: requestedCommands, path: path, environment: environment, installerOutput: true)

            if !process.success?
                ISM::Error.show(className: "ISM::Software #{information.colouredFullVersionName}",
                                functionName: "runCmakeCommand",
                                errorTitle: ISM::Error::Default::ExecutionTitle,
                                error: ISM::Error::Default::ExecutionReason,
                                failedProcess: process)
            end
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        def runQmakeCommand(arguments = String.new, path = String.new, environment = Hash(String, String).new)
            executable = Ism.getResolvedBuildVariable(variable: "QMAKE", explicit: environment)
            requestedCommands = "#{Process.quote(executable)} #{arguments}"

            requestedCommands = checkedCommand(command: requestedCommands, path: path, api: {{@def.name.stringify}})
            process = Ism.runSystemCommand(command: requestedCommands, path: path, environment: environment, installerOutput: true)

            if !process.success?
                ISM::Error.show(className: "ISM::Software #{information.colouredFullVersionName}",
                                functionName: "runQmakeCommand",
                                errorTitle: ISM::Error::Default::ExecutionTitle,
                                error: ISM::Error::Default::ExecutionReason,
                                failedProcess: process)
            end
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        def runMesonCommand(arguments = String.new, path = String.new, environment = Hash(String, String).new)
            requestedCommands = "meson #{arguments}"

            requestedCommands = checkedCommand(command: requestedCommands, path: path, api: {{@def.name.stringify}})
            process = Ism.runSystemCommand(command: requestedCommands, path: path, environment: environment, installerOutput: true)

            if !process.success?
                ISM::Error.show(className: "ISM::Software #{information.colouredFullVersionName}",
                                functionName: "runMesonCommand",
                                errorTitle: ISM::Error::Default::ExecutionTitle,
                                error: ISM::Error::Default::ExecutionReason,
                                failedProcess: process)
            end
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        def runNinjaCommand(arguments = String.new, path = String.new, environment = Hash(String, String).new)

            environment = Ism.commandEnvironment(explicit: environment)
            prefix = Ism.effectiveMakeOptions

            requestedCommands = "ninja #{prefix} #{arguments}"

            requestedCommands = checkedCommand(command: requestedCommands, path: path, api: {{@def.name.stringify}})
            process = Ism.runSystemCommand(command: requestedCommands, path: path, environment: environment, installerOutput: true)

            if !process.success?
                ISM::Error.show(className: "ISM::Software #{information.colouredFullVersionName}",
                                functionName: "runNinjaCommand",
                                errorTitle: ISM::Error::Default::ExecutionTitle,
                                error: ISM::Error::Default::ExecutionReason,
                                failedProcess: process)
            end
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        def runPwconvCommand(arguments = String.new)
            requestedCommands = "pwconv #{arguments}"

            requestedCommands = checkedCommand(command: requestedCommands, path: Default::Separator, api: {{@def.name.stringify}})
            process = Ism.runSystemCommand( command: requestedCommands,
                                            installerOutput: true,
                                            asRoot: true)

            if !process.success?
                ISM::Error.show(className: "ISM::Software #{information.colouredFullVersionName}",
                                functionName: "runPwconvCommand",
                                errorTitle: ISM::Error::Default::ExecutionTitle,
                                error: ISM::Error::Default::ExecutionReason,
                                failedProcess: process)
            end
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        def runGrpconvCommand(arguments = String.new)
            requestedCommands = "grpconv #{arguments}"

            requestedCommands = checkedCommand(command: requestedCommands, path: Default::Separator, api: {{@def.name.stringify}})
            process = Ism.runSystemCommand( command: requestedCommands,
                                            installerOutput: true,
                                            asRoot: true)

            if !process.success?
                ISM::Error.show(className: "ISM::Software #{information.colouredFullVersionName}",
                                functionName: "runGrpconvCommand",
                                errorTitle: ISM::Error::Default::ExecutionTitle,
                                error: ISM::Error::Default::ExecutionReason,
                                failedProcess: process)
            end
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        def runUdevadmCommand(arguments : String)
            requestedCommands = "udevadm #{arguments}"

            requestedCommands = checkedCommand(command: requestedCommands, path: Default::Separator, api: {{@def.name.stringify}})
            process = Ism.runSystemCommand( command: requestedCommands,
                                            installerOutput: true,
                                            asRoot: true)

            if !process.success?
                ISM::Error.show(className: "ISM::Software #{information.colouredFullVersionName}",
                                functionName: "runUdevadmCommand",
                                errorTitle: ISM::Error::Default::ExecutionTitle,
                                error: ISM::Error::Default::ExecutionReason,
                                failedProcess: process)
            end
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        def runDbusUuidgenCommand(arguments = String.new)
            requestedCommands = "dbus-uuidgen #{arguments}"

            requestedCommands = checkedCommand(command: requestedCommands, path: Default::Separator, api: {{@def.name.stringify}})
            process = Ism.runSystemCommand( command: requestedCommands,
                                            installerOutput: true,
                                            asRoot: true)

            if !process.success?
                ISM::Error.show(className: "ISM::Software #{information.colouredFullVersionName}",
                                functionName: "runDbusUuidgenCommand",
                                errorTitle: ISM::Error::Default::ExecutionTitle,
                                error: ISM::Error::Default::ExecutionReason,
                                failedProcess: process)
            end
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        def runMakeinfoCommand(arguments : String, path = String.new)
            requestedCommands = "makeinfo #{arguments}"

            requestedCommands = checkedCommand(command: requestedCommands, path: path, api: {{@def.name.stringify}})
            process = Ism.runSystemCommand(command: requestedCommands, path: path, installerOutput: true)

            if !process.success?
                ISM::Error.show(className: "ISM::Software #{information.colouredFullVersionName}",
                                functionName: "runMakeinfoCommand",
                                errorTitle: ISM::Error::Default::ExecutionTitle,
                                error: ISM::Error::Default::ExecutionReason,
                                failedProcess: process)
            end
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        def runInstallInfoCommand(arguments : String)
            requestedCommands = "install-info #{arguments}"

            requestedCommands = checkedCommand(command: requestedCommands, path: Default::Separator, api: {{@def.name.stringify}})
            process = Ism.runSystemCommand( command: requestedCommands,
                                            installerOutput: true,
                                            asRoot: true)

            if !process.success?
                ISM::Error.show(className: "ISM::Software #{information.colouredFullVersionName}",
                                functionName: "runInstallInfoCommand",
                                errorTitle: ISM::Error::Default::ExecutionTitle,
                                error: ISM::Error::Default::ExecutionReason,
                                failedProcess: process)
            end
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        def runAutoconfCommand(arguments = String.new, path = String.new, environment = Hash(String, String).new)
            requestedCommands = "autoconf #{arguments}"

            requestedCommands = checkedCommand(command: requestedCommands, path: path, api: {{@def.name.stringify}})
            process = Ism.runSystemCommand(command: requestedCommands, path: path, environment: environment, installerOutput: true)

            if !process.success?
                ISM::Error.show(className: "ISM::Software #{information.colouredFullVersionName}",
                                functionName: "runAutoconfCommand",
                                errorTitle: ISM::Error::Default::ExecutionTitle,
                                error: ISM::Error::Default::ExecutionReason,
                                failedProcess: process)
            end
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        def runAutoreconfCommand(arguments = String.new, path = String.new, environment = Hash(String, String).new)
            requestedCommands = "autoreconf #{arguments}"

            requestedCommands = checkedCommand(command: requestedCommands, path: path, api: {{@def.name.stringify}})
            process = Ism.runSystemCommand(command: requestedCommands, path: path, environment: environment, installerOutput: true)

            if !process.success?
                ISM::Error.show(className: "ISM::Software #{information.colouredFullVersionName}",
                                functionName: "runAutoreconfCommand",
                                errorTitle: ISM::Error::Default::ExecutionTitle,
                                error: ISM::Error::Default::ExecutionReason,
                                failedProcess: process)
            end
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end


        def runGunzipCommand(arguments : String, path = String.new)
            requestedCommands = "gunzip #{arguments}"

            requestedCommands = checkedCommand(command: requestedCommands, path: path, api: {{@def.name.stringify}})
            process = Ism.runSystemCommand(command: requestedCommands, path: path, installerOutput: true)

            if !process.success?
                ISM::Error.show(className: "ISM::Software #{information.colouredFullVersionName}",
                                functionName: "runGunzipCommand",
                                errorTitle: ISM::Error::Default::ExecutionTitle,
                                error: ISM::Error::Default::ExecutionReason,
                                failedProcess: process)
            end
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        # Run the staged program with a private trust configuration supplied by the port.
        # An empty anchor directory must not expose certificates from the running system.
        def runMakeCaCommand(executable : String, arguments : Array(String), configuration : String, requiredFiles : Array(String))
            environment = ["/usr/bin/env", "-i", "PATH=/usr/bin:/usr/sbin:/bin:/sbin",
                           "HOME=#{configuration}", "XDG_CONFIG_HOME=#{configuration}"]
            checkedCommand(command: Process.quote(executable), path: Default::Separator, api: {{@def.name.stringify}})
            probe = Process.quote(environment + ["trust", "list", "--filter=ca-anchors"])
            output = IO::Memory.new
            status = Ism.runSystemCommand(command: probe, output: output)

            if !status.success? || !output.empty?
                raise IO::Error.new(Default::MakeCaIsolationFailure)
            end

            command = Process.quote(environment + [executable] + arguments)
            process = Ism.runSystemCommand(command: command, installerOutput: true)

            if !process.success?
                ISM::Error.show(className: "ISM::Software #{information.colouredFullVersionName}",
                                functionName: "runMakeCaCommand",
                                errorTitle: ISM::Error::Default::ExecutionTitle,
                                error: Default::MakeCaFailure,
                                failedProcess: process)
            end

            # Some extraction failures leave an empty bundle even with a zero exit status.
            requiredFiles.each do |relative|
                path = File.join(stagingPathNoChroot, Ism.settings.rootPath, relative)

                if !File.file?(path) || File.size(path) == 0
                    raise IO::Error.new(Default::MissingCertificateOutput % relative)
                end
            end
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        module Default
            CatalogRemove = "--remove"
            CatalogCreate = "--create"
        end

        def runInstallCatalogCommand(arguments : String)
            parts = Process.parse_arguments(arguments)

            if parts.first? == Default::CatalogRemove && !File.file?(File.join(Ism.settings.rootPath, parts[1]))
                return
            end


            requestedCommands = "install-catalog #{arguments}"

            requestedCommands = checkedCommand(command: requestedCommands, path: Default::Separator, api: {{@def.name.stringify}})
            process = Ism.runSystemCommand( command: requestedCommands,
                                            installerOutput: true,
                                            asRoot: true)

            if !process.success?
                ISM::Error.show(className: "ISM::Software #{information.colouredFullVersionName}",
                                functionName: "runInstallCatalogCommand",
                                errorTitle: ISM::Error::Default::ExecutionTitle,
                                error: ISM::Error::Default::ExecutionReason,
                                failedProcess: process)
            end
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        def runXmlCatalogCommand(arguments : String)
            parts = Process.parse_arguments(arguments)

            if parts.includes?(Default::CatalogCreate) && File.exists?(File.join(Ism.settings.rootPath, parts.last))
                return
            end


            requestedCommands = "xmlcatalog #{arguments}"

            requestedCommands = checkedCommand(command: requestedCommands, path: Default::Separator, api: {{@def.name.stringify}})
            process = Ism.runSystemCommand( command: requestedCommands,
                                            installerOutput: true,
                                            asRoot: true)

            if !process.success?
                ISM::Error.show(className: "ISM::Software #{information.colouredFullVersionName}",
                                functionName: "runXmlCatalogCommand",
                                errorTitle: ISM::Error::Default::ExecutionTitle,
                                error: ISM::Error::Default::ExecutionReason,
                                failedProcess: process)
            end
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        def runGtkQueryImmodules2Command(arguments = String.new)
            requestedCommands = "gtk-query-immodules-2.0 #{arguments}"

            requestedCommands = checkedCommand(command: requestedCommands, path: Default::Separator, api: {{@def.name.stringify}})
            process = Ism.runSystemCommand( command: requestedCommands,
                                            installerOutput: true,
                                            asRoot: true)

            if !process.success?
                ISM::Error.show(className: "ISM::Software #{information.colouredFullVersionName}",
                                functionName: "runGtkQueryImmodules2Command",
                                errorTitle: ISM::Error::Default::ExecutionTitle,
                                error: ISM::Error::Default::ExecutionReason,
                                failedProcess: process)
            end
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        def runGtkQueryImmodules3Command(arguments = String.new)
            requestedCommands = "gtk-query-immodules-3.0 #{arguments}"

            requestedCommands = checkedCommand(command: requestedCommands, path: Default::Separator, api: {{@def.name.stringify}})
            process = Ism.runSystemCommand( command: requestedCommands,
                                            installerOutput: true,
                                            asRoot: true)

            if !process.success?
                ISM::Error.show(className: "ISM::Software #{information.colouredFullVersionName}",
                                functionName: "runGtkQueryImmodules3Command",
                                errorTitle: ISM::Error::Default::ExecutionTitle,
                                error: ISM::Error::Default::ExecutionReason,
                                failedProcess: process)
            end
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        def runGlibCompileSchemasCommand(arguments = String.new)
            requestedCommands = "glib-compile-schemas #{arguments}"

            requestedCommands = checkedCommand(command: requestedCommands, path: Default::Separator, api: {{@def.name.stringify}})
            process = Ism.runSystemCommand( command: requestedCommands,
                                            installerOutput: true,
                                            asRoot: true)

            if !process.success?
                ISM::Error.show(className: "ISM::Software #{information.colouredFullVersionName}",
                                functionName: "runGlibCompileSchemasCommand",
                                errorTitle: ISM::Error::Default::ExecutionTitle,
                                error: ISM::Error::Default::ExecutionReason,
                                failedProcess: process)
            end
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        def runGdkPixbufQueryLoadersCommand(arguments = String.new)
            requestedCommands = "gdk-pixbuf-query-loaders #{arguments}"

            requestedCommands = checkedCommand(command: requestedCommands, path: Default::Separator, api: {{@def.name.stringify}})
            process = Ism.runSystemCommand(command: requestedCommands, installerOutput: true)

            if !process.success?
                ISM::Error.show(className: "ISM::Software #{information.colouredFullVersionName}",
                                functionName: "runGdkPixbufQueryLoadersCommand",
                                errorTitle: ISM::Error::Default::ExecutionTitle,
                                error: ISM::Error::Default::ExecutionReason,
                                failedProcess: process)
            end
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        def runUpdateMimeDatabaseCommand(arguments = String.new)
            requestedCommands = "update-mime-database #{arguments}"

            requestedCommands = checkedCommand(command: requestedCommands, path: Default::Separator, api: {{@def.name.stringify}})
            process = Ism.runSystemCommand(command: requestedCommands, installerOutput: true)

            if !process.success?
                ISM::Error.show(className: "ISM::Software #{information.colouredFullVersionName}",
                                functionName: "runUpdateMimeDatabaseCommand",
                                errorTitle: ISM::Error::Default::ExecutionTitle,
                                error: ISM::Error::Default::ExecutionReason,
                                failedProcess: process)
            end
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        def runCargoCommand(arguments : String, path = String.new, environment = Hash(String, String).new)
            executable = Ism.getResolvedBuildVariable(variable: "CARGO", explicit: environment)
            requestedCommands = "#{Process.quote(executable)} #{arguments}"

            requestedCommands = checkedCommand(command: requestedCommands, path: path, api: {{@def.name.stringify}})
            process = Ism.runSystemCommand(command: requestedCommands, path: path, environment: environment, installerOutput: true)

            if !process.success?
                ISM::Error.show(className: "ISM::Software #{information.colouredFullVersionName}",
                                functionName: "runCargoCommand",
                                errorTitle: ISM::Error::Default::ExecutionTitle,
                                error: ISM::Error::Default::ExecutionReason,
                                failedProcess: process)
            end
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        def runXargoCommand(arguments : String, path = String.new)
            requestedCommands = "xargo #{arguments}"

            requestedCommands = checkedCommand(command: requestedCommands, path: path, api: {{@def.name.stringify}})
            process = Ism.runSystemCommand(command: requestedCommands, path: path, installerOutput: true)

            if !process.success?
                ISM::Error.show(className: "ISM::Software #{information.colouredFullVersionName}",
                                functionName: "runXargoCommand",
                                errorTitle: ISM::Error::Default::ExecutionTitle,
                                error: ISM::Error::Default::ExecutionReason,
                                failedProcess: process)
            end
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        def runGccCommand(*, source : String, output : String, type : Symbol)
            if type != :build || !LocalTools.safeRelative(path: source) || !LocalTools.safeRelative(path: output)
                raise ArgumentError.new(LocalTools::Default::Invalid)
            end

            path = buildPath
            requestedCommands = LocalTools::Default::Compiler % {Process.quote(source), Process.quote(output)}

            requestedCommands = checkedCommand(command: requestedCommands, path: path, api: {{@def.name.stringify}})
            process = Ism.runSystemCommand(command: requestedCommands, path: path, installerOutput: true)

            if !process.success?
                ISM::Error.show(className: "ISM::Software #{information.colouredFullVersionName}",
                                functionName: "runGccCommand",
                                errorTitle: ISM::Error::Default::ExecutionTitle,
                                error: ISM::Error::Default::ExecutionReason,
                                failedProcess: process)
            end
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        def runRcUpdateCommand(arguments = String.new)
            requestedCommands = "rc-update #{arguments}"

            requestedCommands = checkedCommand(command: requestedCommands, path: Default::Separator, api: {{@def.name.stringify}})
            process = Ism.runSystemCommand( command: requestedCommands,
                                            installerOutput: true,
                                            asRoot: true)

            if !process.success?
                ISM::Error.show(className: "ISM::Software #{information.colouredFullVersionName}",
                                functionName: "runRcUpdateCommand",
                                errorTitle: ISM::Error::Default::ExecutionTitle,
                                error: ISM::Error::Default::ExecutionReason,
                                failedProcess: process)
            end
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        def runAlsactlCommand(arguments = String.new)
            requestedCommands = "alsactl #{arguments}"

            requestedCommands = checkedCommand(command: requestedCommands, path: Default::Separator, api: {{@def.name.stringify}})
            process = Ism.runSystemCommand( command: requestedCommands,
                                            installerOutput: true,
                                            asRoot: true)

            if !process.success?
                ISM::Error.show(className: "ISM::Software #{information.colouredFullVersionName}",
                                functionName: "runAlsactlCommand",
                                errorTitle: ISM::Error::Default::ExecutionTitle,
                                error: ISM::Error::Default::ExecutionReason,
                                failedProcess: process)
            end
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        def runGtkUpdateIconCacheCommand(arguments = String.new)
            requestedCommands = "gtk-update-icon-cache #{arguments}"

            requestedCommands = checkedCommand(command: requestedCommands, path: Default::Separator, api: {{@def.name.stringify}})
            process = Ism.runSystemCommand( command: requestedCommands,
                                            installerOutput: true,
                                            asRoot: true)

            if !process.success?
                ISM::Error.show(className: "ISM::Software #{information.colouredFullVersionName}",
                                functionName: "runGtkUpdateIconCacheCommand",
                                errorTitle: ISM::Error::Default::ExecutionTitle,
                                error: ISM::Error::Default::ExecutionReason,
                                failedProcess: process)
            end
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        def runUpdateDesktopDatabaseCommand(arguments = String.new)
            requestedCommands = "update-desktop-database #{arguments}"

            requestedCommands = checkedCommand(command: requestedCommands, path: Default::Separator, api: {{@def.name.stringify}})
            process = Ism.runSystemCommand( command: requestedCommands,
                                            installerOutput: true,
                                            asRoot: true)

            if !process.success?
                ISM::Error.show(className: "ISM::Software #{information.colouredFullVersionName}",
                                functionName: "runUpdateDesktopDatabaseCommand",
                                errorTitle: ISM::Error::Default::ExecutionTitle,
                                error: ISM::Error::Default::ExecutionReason,
                                failedProcess: process)
            end
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        def runZicCommand(arguments : String, path = String.new)
            requestedCommands = "zic #{arguments}"

            requestedCommands = checkedCommand(command: requestedCommands, path: Default::Separator, api: {{@def.name.stringify}})
            process = Ism.runSystemCommand( command: requestedCommands,
                                            installerOutput: true,
                                            asRoot: true,
                                            path: path)

            if !process.success?
                ISM::Error.show(className: "ISM::Software #{information.colouredFullVersionName}",
                                functionName: "runZicCommand",
                                errorTitle: ISM::Error::Default::ExecutionTitle,
                                error: ISM::Error::Default::ExecutionReason,
                                failedProcess: process)
            end
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        def prepareOpenrcServiceInstallation(path : String, name : String)
            servicesPath = "/etc/init.d/"

            createDirectory("#{stagingPath}#{Ism.settings.rootPath}#{servicesPath}")
            moveFile(path,"#{stagingPath}#{Ism.settings.rootPath}#{servicesPath}#{name}")
            service = File.join(stagingPathNoChroot, Ism.settings.rootPath, servicesPath, name)

            if File.info?(service, follow_symlinks: false).try(&.file?)
                File.chmod(service, Default::ServiceMode)
            end

            rescue exception
                ISM::Error.report(exception, information.colouredFullVersionName)
        end

        def configure
            ISM::Core::Notification.configure(@information)
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        def runConfigureCommand(arguments = String.new, path = String.new, configureDirectory = String.new, environment = Hash(String, String).new, relatedToMainBuild = true)
            checkBootstrap(operation: LocalTools::Default::Configure)
            configureCommand = "#{@buildDirectory && relatedToMainBuild ? ".." : "."}/#{configureDirectory}/configure"

            requestedCommands = "#{Process.quote(configureCommand)} #{arguments}"

            requestedCommands = checkedCommand(command: requestedCommands, path: path, api: {{@def.name.stringify}})
            process = Ism.runSystemCommand(command: requestedCommands, path: path, environment: environment, installerOutput: true)

            if !process.success?
                ISM::Error.show(className: "ISM::Software #{information.colouredFullVersionName}",
                                functionName: "runConfigureCommand",
                                errorTitle: ISM::Error::Default::ExecutionTitle,
                                error: ISM::Error::Default::ExecutionReason,
                                failedProcess: process)
            end
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end
        
        def build
            ISM::Core::Notification.build(@information)
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        def runPerlMakefileCommand(path = String.new)
            executable = Ism.getResolvedBuildVariable(variable: "PERL")
            requestedCommands = "#{Process.quote(executable)} Makefile.PL"

            requestedCommands = checkedCommand(command: requestedCommands, path: path, api: {{@def.name.stringify}})
            process = Ism.runSystemCommand(command: requestedCommands, path: path, installerOutput: true)

            if !process.success?
                ISM::Error.show(className: "ISM::Software #{information.colouredFullVersionName}",
                                functionName: "runPerlMakefileCommand",
                                errorTitle: ISM::Error::Default::ExecutionTitle,
                                error: ISM::Error::Default::ExecutionReason,
                                failedProcess: process)
            end
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        def runCpanCommand(arguments = String.new)
            requestedCommands = "cpan #{arguments}"

            requestedCommands = checkedCommand(command: requestedCommands, path: Default::Separator, api: {{@def.name.stringify}})
            process = Ism.runSystemCommand( command: requestedCommands,
                                            installerOutput: true,
                                            asRoot: true)

            if !process.success?
                ISM::Error.show(className: "ISM::Software #{information.colouredFullVersionName}",
                                functionName: "runCpanCommand",
                                errorTitle: ISM::Error::Default::ExecutionTitle,
                                error: ISM::Error::Default::ExecutionReason,
                                failedProcess: process)
            end
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        def runDircolorsCommand(arguments = String.new)
            requestedCommands = "dircolors #{arguments}"

            requestedCommands = checkedCommand(command: requestedCommands, path: Default::Separator, api: {{@def.name.stringify}})
            process = Ism.runSystemCommand( command: requestedCommands,
                                            installerOutput: true,
                                            asRoot: true)

            if !process.success?
                ISM::Error.show(className: "ISM::Software #{information.colouredFullVersionName}",
                                functionName: "runDircolorsCommand",
                                errorTitle: ISM::Error::Default::ExecutionTitle,
                                error: ISM::Error::Default::ExecutionReason,
                                failedProcess: process)
            end
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        def runDepmodCommand(arguments = String.new)
            requestedCommands = "depmod #{arguments}"

            requestedCommands = checkedCommand(command: requestedCommands, path: Default::Separator, api: {{@def.name.stringify}})
            process = Ism.runSystemCommand( command: requestedCommands,
                                            installerOutput: true,
                                            asRoot: true)

            if !process.success?
                ISM::Error.show(className: "ISM::Software #{information.colouredFullVersionName}",
                                functionName: "runDepmodCommand",
                                errorTitle: ISM::Error::Default::ExecutionTitle,
                                error: ISM::Error::Default::ExecutionReason,
                                failedProcess: process)
            end
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        def runSshKeygenCommand(arguments = String.new)
            requestedCommands = "ssh-keygen #{arguments}"

            requestedCommands = checkedCommand(command: requestedCommands, path: Default::Separator, api: {{@def.name.stringify}})
            process = Ism.runSystemCommand(command: requestedCommands, installerOutput: true)

            if !process.success?
                ISM::Error.show(className: "ISM::Software #{information.colouredFullVersionName}",
                                functionName: "runSshKeygenCommand",
                                errorTitle: ISM::Error::Default::ExecutionTitle,
                                error: ISM::Error::Default::ExecutionReason,
                                failedProcess: process)
            end
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        def runMakeCommand(arguments = String.new, path = String.new, environment = Hash(String, String).new, environmentTool = String.new)

            environment = Ism.commandEnvironment(explicit: environment)
            checkBootstrap(operation: LocalTools::Default::Make)
            environment = localEnvironment(name: environmentTool, environment: environment)
            prefix = Ism.effectiveMakeOptions

            requestedCommands = "make #{prefix} #{arguments}"

            requestedCommands = checkedCommand(command: requestedCommands, path: path, api: {{@def.name.stringify}})
            process = Ism.runSystemCommand(command: requestedCommands, path: path, environment: environment, installerOutput: true)

            if !process.success?
                ISM::Error.show(className: "ISM::Software #{information.colouredFullVersionName}",
                                functionName: "runMakeCommand",
                                errorTitle: ISM::Error::Default::ExecutionTitle,
                                error: ISM::Error::Default::ExecutionReason,
                                failedProcess: process)
            end
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        def prepareInstallation
            ISM::Core::Notification.prepareInstallation(@information)
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        def recordInstallationInformation : Tuple(UInt128, UInt128, UInt128, UInt128)
            directoryNumber = UInt128.new(0)
            symlinkNumber = UInt128.new(0)
            fileNumber = UInt128.new(0)
            totalSize = UInt128.new(0)

            filesList = Dir.glob(["#{stagingPathNoChroot}/**/*"], match: :dot_files)

            directoryNumber = UInt128.new(0)
            symlinkNumber = UInt128.new(0)
            fileNumber = UInt128.new(0)
            totalSize = UInt128.new(0)

            filesList.each do |entry|

                finalDestination = "/#{entry.sub(stagingPathNoChroot,"")}"

                if File.directory?(entry)
                    if !Dir.exists?(finalDestination)
                        directoryNumber += 1
                    end
                else
                    if File.symlink?(entry)
                        symlinkNumber += 1
                    else
                        fileNumber += 1
                        totalSize += File.size(entry)
                    end
                end

            end

            return directoryNumber, symlinkNumber, fileNumber, totalSize

            rescue exception
                ISM::Error.report(exception, information.colouredFullVersionName)
        end

        def updateSystemCache
            ISM::Core::Notification.updateSystemCache

            Ism.refreshLibraryCache
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        def deploy
            ISM::Core::Notification.deploy
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        # Publish a staged regular file without overwriting an inode used by running processes.
        # Example: a new library replaces the old pathname while existing readers keep the old file.
        private def installRegularFile(source : String, destination : String,
                                       descriptor : Software::SecurityDescriptor?, metadata : Software::SecurityMetadata?)
            if !metadata || !descriptor
                if renameStagedFile(source: source, destination: destination)
                    return
                end
            end

            publishInstallationCopy(source: source, destination: destination, descriptor: descriptor, metadata: metadata)

            if metadata && descriptor
                metadata.applyLabel(destination, descriptor.selinux.label)
            end

            File.delete(source)
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        # Return false only when the staged file must cross a filesystem boundary.
        # Example: a separate /tmp mount requires a copy into the destination directory.
        private def renameStagedFile(source : String, destination : String) : Bool
            File.rename(source, destination)
            return true

            rescue exception : File::Error
                if exception.os_error != Errno::EXDEV
                    raise exception
                end

                return false
        end

        # Prepare the contents and permissions beside the destination before one atomic rename.
        # Example: a failed copy leaves the previous executable available and the staged file intact.
        private def publishInstallationCopy(source : String, destination : String,
                                            descriptor : Software::SecurityDescriptor?, metadata : Software::SecurityMetadata?)
            File.tempfile(Default::InstallationFilePrefix, nil, dir: File.dirname(destination)) do |temporary|
                begin
                    File.open(source, "rb") do |input|
                        IO.copy(input, temporary)
                    end

                    temporary.close
                    information = File.info(source)
                    File.utime(information.modification_time, information.modification_time, temporary.path)

                    if metadata && descriptor
                        metadata.apply(temporary.path, descriptor, label: false)
                    else
                        File.chmod(temporary.path, information.permissions)
                    end

                    File.rename(temporary.path, destination)
                rescue exception
                    File.delete?(temporary.path)
                    raise exception
                end
            end
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        private def installStagedSymlink(source : String, destination : String, privileged : Bool)
            if privileged
                File.chown(source, 0, 0, follow_symlinks: false)
            end
            File.rename(source, destination)

            rescue exception : File::Error
            unless exception.os_error == Errno::EXDEV
                raise exception
            end

            temporaryDirectory = File.tempname(".ism-link-", nil, dir: File.dirname(destination))
            Dir.mkdir(temporaryDirectory, 0o700)
            begin
                linkPath = File.join(temporaryDirectory, "link")
                File.symlink(File.readlink(source), linkPath)
                File.rename(linkPath, destination)
                File.delete(source)
            ensure
                FileUtils.rm_r(temporaryDirectory)
            end
        end

        #Special function to improve performance (Internal use only)
        @defaultSymlinks = Hash(String, Tuple(String, String?)).new
        @replaceableInstalledSymlinks = Set(String).new

        # Offers a link to the newest installed release of this package in an optional major or minor series.
        def declareDefaultSymlink(path : String, target : String, versionSeries : Int32 | String | Nil = nil)
            if !path.starts_with?(File::SEPARATOR) || path != File.expand_path(path) || path == File::SEPARATOR_STRING || target.empty?
                raise ArgumentError.new(ISM::Software::Default::InvalidDefaultSymlinkText)
            end

            series = versionSeries.try(&.to_s)

            if series && !series.matches?(ISM::Software::Default::DefaultSymlinkVersionSeriesPattern)
                raise ArgumentError.new(ISM::Software::Default::InvalidDefaultSymlinkSeriesText % {series.inspect})
            end

            @defaultSymlinks[path] = {target, series}
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        private def stageDefaultSymlinks(stagedRoot : String)
            if @defaultSymlinks.empty?
                return
            end

            current = SemanticVersion.parse(@information.version)
            replacedName = Ism.replacedVersion(software: @information).try { |entry| entry.fullVersionName }

            installedVersions = Ism.completedInstalledSoftwares.select do |software|
                software.fullName == @information.fullName && software.fullVersionName != replacedName
            end.map { |software| SemanticVersion.parse(software.version) }
            currentSeries = [current.major.to_s, (ISM::Software::Default::MajorMinorVersionSeriesFormat % {current.major, current.minor})]

            stagedRootPrefix = "#{stagedRoot}#{File::SEPARATOR_STRING}"

            @defaultSymlinks.each do |path, (target, series)|
                if series && !currentSeries.includes?(series)
                    next
                end

                newerRelease = installedVersions.any? do |version|
                    version > current && (series.nil? || series == version.major.to_s || series == (ISM::Software::Default::MajorMinorVersionSeriesFormat % {version.major, version.minor}))
                end

                if !newerRelease
                    linkPath = File.join(stagedRoot, path.lchop(File::SEPARATOR))
                    targetPath = File.expand_path(target, File.dirname(path))
                    stagedTarget = File.join(stagedRoot, targetPath.lchop(File::SEPARATOR))

                    if !File.exists?(stagedTarget) || !File.realpath(stagedTarget).starts_with?(stagedRootPrefix)
                        raise IO::Error.new(ISM::Software::Default::DefaultSymlinkTargetMustBeStagedText % {path, target})
                    end

                    parent = File.dirname(linkPath)
                    existingParent = parent

                    until Dir.exists?(existingParent)
                        existingParent = File.dirname(existingParent)
                    end
                    resolvedParent = File.realpath(existingParent)

                    if resolvedParent != stagedRoot && !resolvedParent.starts_with?(stagedRootPrefix)
                        raise IO::Error.new(ISM::Software::Default::DefaultSymlinkParentOutsideStagingText % {path})
                    end

                    Dir.mkdir_p(parent)
                    File.symlink(target, linkPath)
                    @replaceableInstalledSymlinks.add(path)
                end
            end
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        # Allows the installer to take ownership of a staged symlink from an older release.
        def allowInstalledSymlinkReplacement(path : String)
            if !path.starts_with?(File::SEPARATOR) || path != File.expand_path(path) || path == File::SEPARATOR_STRING
                raise ArgumentError.new(ISM::Software::Default::InvalidInstalledSymlinkPathText % {path.inspect})
            end

            @replaceableInstalledSymlinks.add(path)
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        # Checks permissions to replace named symlinks before moving any staged entry.
        private def checkInstalledSymlinkReplacements(stagedRoot : String, targetRoot : String)
            @replaceableInstalledSymlinks.each do |path|
                relativePath = path.lchop(File::SEPARATOR)
                stagedPath = File.join(stagedRoot, relativePath)
                destination = File.join(targetRoot, relativePath)

                if !File.symlink?(stagedPath)
                    raise IO::Error.new(ISM::Software::Default::InstalledSymlinkReplacementMustBeStagedText % {path})
                end

                owners = Ism.installedSoftwares.select do |software|
                    software.installedFilePaths.includes?(path)
                end

                currentVersion = SemanticVersion.parse(@information.version)
                replacedName = Ism.replacedVersion(software: @information).try { |entry| entry.fullVersionName }

                allowed = owners.all? do |owner|
                    owner.fullName == @information.fullName &&
                        (SemanticVersion.parse(owner.version) <= currentVersion || owner.fullVersionName == replacedName)
                end

                existing = File.info?(destination, follow_symlinks: false)

                if !allowed || (existing && (!existing.symlink? || owners.empty?))
                    raise IO::Error.new(ISM::Software::Default::CannotReplaceInstalledSymlinkText % {path})
                end
            end
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        def install(preserveLibtoolArchives = false)
            ISM::Core::Notification.install(@information)

            handleChroot = Ism.targetSystemInformation.handleChroot
            condition = handleChroot || Ism.settings.rootPath == "/"

            if manager = Ism.installationManager
                manager.request(Core::TaskChannel::Operation::OpenPublication)
            elsif handleChroot
                ISM::Core::Security.unlockSystemAccess(commandLine: Ism)
            end

            targetRoot = File.realpath(Ism.settings.rootPath)
            stagedRoot = File.expand_path("#{stagingPathNoChroot}/#{Ism.settings.rootPath}").rstrip('/')
            stageDefaultSymlinks(stagedRoot: stagedRoot)
            # Publish the header set together with its ownership transfer.
            if self.is_a?(KernelSourcesSoftware)
                headers = Ism.prepareHeaderTransfer(@information, stagedRoot)
            end
            fileList = Dir.glob(["#{stagedRoot}/**/*"], match: :dot_files).sort

            if headers
                prefix = File.join(stagedRoot, KernelHeaders::Default::IncludeDirectory)
                fileList.reject! { |entry| entry == prefix || entry.starts_with?("#{prefix}/") }
            end
            Ism.registry.guardFiles(targetRoot, stagedRoot, fileList, @information.fullVersionName)
            replaced = Ism.replacedVersion(software: @information)
            previousFiles = previousInstalledFiles(replaced: replaced)
            predecessor = replaced

            if File.file?(@information.installedFilePath)
                predecessor = Information.loadConfiguration(path: @information.installedFilePath)
            end

            if prior = predecessor
                @information.configurationChanges = prior.configurationChanges.dup
                @information.configurationHistory = prior.configurationHistory.dup
            else
                @information.configurationChanges.clear
                @information.configurationHistory.clear
            end

            declared = Configuration::Lifecycle.declared(software: @information)
            descriptors = [] of Configuration::ConfigFile
            deleted = [] of Information::InstalledFile

            unless @information.passEnabled
                Core::Security.runAsSuperUser(validCondition: condition) do
                    descriptors = Configuration::Lifecycle.defaults(software: @information, staged: stagedRoot)
                    Configuration::Lifecycle.inspectUpgrade(software: @information, replaced: predecessor, staged: stagedRoot, previous: previousFiles)
                end
            end
            Ism.libraryProviders.clearSelection
            if condition && !@information.passEnabled
                stageLibraryProviders(targetRoot: targetRoot, stagedRoot: stagedRoot, fileList: fileList,
                                      previousFiles: previousFiles, replaced: replaced)
            end

            installedPaths = Hash(String, String).new
            securityMap = (condition && !fileList.empty?) ? @information.securityMap : nil
            securityMetadata = securityMap ? Software::SecurityMetadata.new(Ism) : nil
            securityEntries = Hash(Tuple(String, String?), Software::SecurityDescriptor).new
            securityMapNoticePending = handleChroot && !securityMetadata.nil?

            unless fileList.empty?
                mountGuard = securityMetadata.try { |metadata| metadata.mountGuard } ||
                             Software::SecurityMetadata::MountGuard.new(targetRoot)
                fileList.each do |entry|
                    if installableStagedEntry?(entry: entry, preserveLibtoolArchives: preserveLibtoolArchives)
                        destination, _ = stagedInstallationPath(entry, stagedRoot, targetRoot)
                        mountGuard.checkDestination(path: destination)
                    end
                end
            end

            stripping = Stripping.new(@information.resources["STRIPPING"]?)

            if stripping.enabled
                ISM::Core::Notification.stripFiles
                stripping.run(stagedRoot, fileList, Ism.settings.systemTargetArchitecture)
            end

            preservedConfigurations = Hash(String, String?).new
            Ism.retiringLibraries.clear
            Ism.libraryInspectionIncomplete = false
            if !@information.passEnabled && !previousFiles.empty?
                compareInstalledLibraries(targetRoot: targetRoot, stagedRoot: stagedRoot, previousFiles: previousFiles,
                                          fileList: fileList, preserveLibtoolArchives: preserveLibtoolArchives)
            end

            Core::Security.runAsSuperUser(validCondition: condition) do
                otherVersionsFiles = retainedOwnerPaths(replaced: replaced, fileList: fileList, stagedRoot: stagedRoot)
                previousVersionFiles = previousFiles.keys.to_set
                previousVersionFiles.concat(Ism.libraryProviders.links)
                checkInstalledSymlinkReplacements(stagedRoot: stagedRoot, targetRoot: targetRoot)
                if !@replaceableInstalledSymlinks.empty?
                    paths = @replaceableInstalledSymlinks.map { |path| File.join(stagedRoot, path.lchop('/')) }
                    fileList = (fileList - paths) + paths
                end
                if !Ism.libraryProviders.links.empty?
                    links = Ism.libraryProviders.links.map { |link| File.join(stagedRoot, link.lchop('/')) }
                    fileList = (fileList - links) + links
                end

                sharedPaths = checkOtherVersionPaths(fileList: fileList, ownedPaths: otherVersionsFiles, replacedName: replaced.try(&.fullVersionName),
                                                    stagedRoot: stagedRoot, targetRoot: targetRoot,
                                                    preserveLibtoolArchives: preserveLibtoolArchives)

                fileList.each do |entry|
                    unless installableStagedEntry?(entry: entry, preserveLibtoolArchives: preserveLibtoolArchives)
                        next
                    end
                    finalDestination, recordedFilePath = stagedInstallationPath(entry, stagedRoot, targetRoot)

                    previousFile = previousFiles[recordedFilePath]?
                    config = descriptors.find { |item| item.path == recordedFilePath }
                    managed = declared.includes?(recordedFilePath) || !!config
                    pinned = !!previousFile && Configuration::Lifecycle.pinned?(software: @information, path: recordedFilePath)

                    if (managed || recordedFilePath.starts_with?(Configuration::Lifecycle::Default::ConfigRoot)) && previousFile &&
                       previousFile.checksum && !File.info?(finalDestination, follow_symlinks: false)
                        deleted << previousFile
                        sharedPaths << recordedFilePath
                        next
                    end

                    if (managed || pinned || recordedFilePath.starts_with?(Configuration::Lifecycle::Default::ConfigRoot)) && File.info(entry, follow_symlinks: false).file?
                        stagedConfiguration = Software::Information::InstalledFile.capture(path: recordedFilePath, installedPath: entry)
                        preservedConfigurations[recordedFilePath] = stagedConfiguration.try(&.checksum)
                    end

                    if pinned || preserveConfiguration(path: recordedFilePath, destination: finalDestination, previous: previousFile, managed: managed)
                        if config && predecessor && previousFile && !previousFile.adoptedConfiguration && !previousFile.generatedConfiguration &&
                           File.info?(finalDestination, follow_symlinks: false).try(&.file?) && File.realpath(finalDestination) == finalDestination
                            live = Configuration::Lifecycle.safeRead(path: finalDestination)
                            merged = Configuration::Lifecycle.merge(file: config, live: live, previous: predecessor, incoming: @information)

                            if merged != live
                                Configuration::Lifecycle.publishMerge(destination: finalDestination, original: live, merged: merged)
                            end
                        end

                        installedPaths[recordedFilePath] = finalDestination
                        sharedPaths << recordedFilePath
                        next
                    end

                    if sharedPaths.includes?(recordedFilePath)
                        installedPaths[recordedFilePath] = finalDestination
                        next
                    end

                    if  !File.info?(finalDestination, follow_symlinks: false) ||
                        previousVersionFiles.includes?(recordedFilePath) ||
                        otherVersionsFiles.includes?(recordedFilePath)
                        installedPaths[recordedFilePath] = finalDestination
                    end

                    if securityMetadata
                        finalDestination = securityMetadata.checkedPath(finalDestination)
                    end
                    staged = File.info(entry, follow_symlinks: false)

                    if targetRoot == "/" && !staged.directory?
                        rememberPreviousLibrary(path: finalDestination, recorded: recordedFilePath)
                    end

                    if staged.symlink?
                        installStagedSymlink(entry, finalDestination, condition)
                        next
                    end

                    descriptor = securityMap.try(&.descriptor(path: recordedFilePath, realPath: entry))
                    createDirectory = staged.directory? && !Dir.exists?(finalDestination)

                    if securityMapNoticePending && securityMetadata && descriptor && (staged.file? || createDirectory)
                        ISM::Core::Notification.applySecurityMap
                        securityMapNoticePending = false
                    end

                    if staged.directory?
                        if createDirectory
                            Dir.mkdir(finalDestination, 0o700)
                            if securityMetadata && descriptor
                                securityMetadata.apply(finalDestination, descriptor)
                            else
                                File.chmod(finalDestination, staged.permissions)
                            end
                        end
                    elsif staged.file?
                        installRegularFile(source: entry, destination: finalDestination,
                                           descriptor: descriptor, metadata: securityMetadata)
                    else
                        raise IO::Error.new("Unsupported staged file type: #{entry}")
                    end

                    if descriptor && (securityMap.try(&.exactTarget(descriptor)) || descriptor.capabilities.presence || !descriptor.acl.permissions.empty? || !descriptor.acl.defaultChildPermissions.empty?)
                        securityEntries[{recordedFilePath, descriptor.type}] = descriptor
                    end
                end

                if securityMap
                    # An exact rule can also describe a path created by the deploy hook.
                    securityMap.descriptors.each do |descriptor|
                        target = securityMap.exactTarget(descriptor)

                        if target && !sharedPaths.includes?(target) && !otherVersionsFiles.includes?(target)
                            securityEntries[{target, descriptor.type}] ||= descriptor
                        end
                    end
                end
            end

            #Update library cache
            updateSystemCache

            # Make recorded paths available if deploy triggers bootstrap replay.
            @bootstrapInstalledPaths = installedPaths.keys

            withToolPhase(phase: LocalTools::Default::Deploy) do
                deploy
            end

            finishBootstrap = targetRoot != "/" && @finishBootstrapSecurityMaps

            if finishBootstrap
                applyBootstrapSecurityMaps(deferUnavailableAccounts: false)
            end

            installedFiles = Core::Security.runAsSuperUser(validCondition: condition) do
                if securityMetadata && !finishBootstrap
                    securityMetadata = Software::SecurityMetadata.new(Ism)

                    securityEntries.each do |(target, type), descriptor|
                        path = File.join(targetRoot, target.lchop('/'))
                        info = File.info?(path, follow_symlinks: false)

                        if info && ((info.file? && type != "directory") || (info.directory? && type != "file"))
                            if securityMapNoticePending
                                ISM::Core::Notification.applySecurityMap
                                securityMapNoticePending = false
                            end
                            securityMetadata.apply(path, descriptor)
                        end
                    end
                end
                captureInstalledFiles(installedPaths: installedPaths)
            end

            # Keep the actual checksum for integrity checks and the staged checksum for future comparisons.
            installedFiles.each do |file|
                file.distributedChecksum = preservedConfigurations[file.path]?
                if original = previousFiles[file.path]?
                    if preservedConfigurations.has_key?(file.path)
                        file.adoptedConfiguration = original.adoptedConfiguration
                        file.generatedConfiguration = original.generatedConfiguration && file.distributedChecksum.nil?
                    end
                end
            end

            installedFiles.concat(deleted)

            if predecessor && !@information.passEnabled
                Configuration::Evolution.files(software: @information, previous: predecessor, records: installedFiles, descriptors: descriptors)
            end

            # A reinstall keeps the current export until the replacement is ready.
            if headers && headers.previous.try(&.fullVersionName) == @information.fullVersionName
                installedFiles.concat(previousFiles.values.select { |file| KernelHeaders.exported?(file.path) })
            end

            if Ism.removeObsoleteInstalledPaths(software: @information, installedFiles: installedFiles, privileged: condition)
                updateSystemCache
            end

            Ism.addInstalledSoftware(softwareInformation: @information,
                                     installedFiles: installedFiles,
                                     transferredSymlinks: @replaceableInstalledSymlinks)
            if headers
                Ism.publishKernelHeaders(headers)
                @information.installedFiles = Ism.installedSoftwares.find! { |item| item.fullVersionName == @information.fullVersionName }.installedFiles
            end
            if replaced && self.is_a?(KernelSourcesSoftware)
                Ism.refreshKernelSelection(replaced, @information)
            end

            if manager = Ism.installationManager
                manager.request(Core::TaskChannel::Operation::ClosePublication)
            elsif Ism.targetSystemInformation.handleChroot
                ISM::Core::Security.lockSystemAccess(commandLine: Ism)
            end

            rescue exception
                ISM::Error.report(exception, information.colouredFullVersionName)
        end

        # Protect every retained owner of a replacement path, including a third software.
        private def retainedOwnerPaths(replaced : Software::Information?, fileList : Array(String), stagedRoot : String) : Set(String)
            paths = Set(String).new
            replacing = Set(String).new

            if replaced
                replacing.concat(replaced.installedFilePaths)
                fileList.each do |entry|
                    replacing.add(entry.lchop(stagedRoot))
                end
            end

            replacedName = replaced.try { |entry| entry.fullVersionName }

            Ism.installedSoftwares.each do |software|
                if software.fullVersionName == @information.fullVersionName || software.fullVersionName == replacedName
                    next
                end

                if software.fullName == @information.fullName
                    paths.concat(software.installedFilePaths)
                elsif replaced
                    software.installedFiles.each do |file|
                        if replacing.includes?(file.path)
                            paths.add(file.path)
                        end
                    end
                end
            end

            return paths
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        # Keep edited configuration files when their contents differ from the recorded checksum.
        # Example: a local /etc/example.conf edit survives both an upgrade and a reinstall.
        private def preserveConfiguration(path : String, destination : String, previous : Software::Information::InstalledFile?, managed : Bool) : Bool
            if !previous || !(managed || path.starts_with?(Configuration::Lifecycle::Default::ConfigRoot))
                return false
            end

            current = Software::Information::InstalledFile.capture(path: path, installedPath: destination)

            if !current || !current.checksum
                return false
            end

            if previous.generatedConfiguration || previous.adoptedConfiguration
                return true
            end
            return current.checksum != (previous.distributedChecksum || previous.checksum)
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        # Maps a staged entry to its destination and recorded path below the target root.
        private def stagedInstallationPath(entry : String, stagedRoot : String, targetRoot : String) : Tuple(String, String)
            recorded = entry.lchop(stagedRoot)
            return {File.join(targetRoot, recorded.lchop('/')), recorded}
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        # Retains the existing libtool archive policy for preflight and installation.
        private def installableStagedEntry?(entry : String, preserveLibtoolArchives : Bool) : Bool
            return File.directory?(entry) || !entry.ends_with?(".la") || preserveLibtoolArchives
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        # Allows unchanged shared files and directories without rewriting another version's files.
        # Checks every shared path before the installation starts moving staged entries.
        private def checkOtherVersionPaths(fileList : Array(String), ownedPaths : Set(String), replacedName : String?, stagedRoot : String, targetRoot : String, preserveLibtoolArchives : Bool) : Set(String)
            shared = Set(String).new

            if ownedPaths.empty?
                return shared
            end

            fileList.each do |entry|
                if !installableStagedEntry?(entry: entry, preserveLibtoolArchives: preserveLibtoolArchives)
                    next
                end

                destination, recorded = stagedInstallationPath(entry, stagedRoot, targetRoot)

                if !ownedPaths.includes?(recorded) || @replaceableInstalledSymlinks.includes?(recorded)
                    next
                end

                existing = File.info?(destination, follow_symlinks: false)

                if !existing
                    next
                end

                staged = File.info(entry, follow_symlinks: false)
                same = staged.directory? && existing.directory?

                if (staged.file? && existing.file?) || (staged.symlink? && existing.symlink?)
                    stagedRecord = Software::Information::InstalledFile.capture(path: recorded, installedPath: entry)
                    currentRecord = Software::Information::InstalledFile.capture(path: recorded, installedPath: destination)
                    same = !!stagedRecord && !!currentRecord && stagedRecord.checksum == currentRecord.checksum
                end

                if !same
                    owners = Ism.installedSoftwares.reject { |item| item.fullVersionName == @information.fullVersionName || item.fullVersionName == replacedName }
                    identities = owners.select { |item| item.installedFilePaths.includes?(recorded) }.map(&.fullVersionName)
                    raise IO::Error.new(Core::Interface.conflict(recorded, identities.join(", "), @information.fullVersionName))
                end

                shared.add(recorded)
            end

            return shared
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        # Track old library files and runtime links only after collision checks have succeeded.
        # Example: skip a development link such as libfoo.so when only the default SDK changes.
        private def rememberPreviousLibrary(path : String, recorded : String)
            if !CommandLine::Default::SharedLibraryPath.matches?(File.basename(recorded))
                return
            end

            if File.symlink?(path) && recorded.ends_with?(".so") && !Ism.libraryProviders.links.includes?(recorded)
                return
            end

            Ism.libraryRestarts.remember(path: path)
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        # Only the selected replacement and the current version can yield a runtime path.
        # Example: adding a parallel release keeps the previously installed owner protected.
        private def stageLibraryProviders(targetRoot : String, stagedRoot : String, fileList : Array(String),
                                          previousFiles, replaced : Software::Information?)
            retained = Ism.installedSoftwares.reject do |software|
                software.fullVersionName == @information.fullVersionName ||
                    (replaced && software.fullVersionName == replaced.fullVersionName)
            end

            Ism.loadLibraryDirectories(root: targetRoot)
            Ism.libraryProviders.stage(root: targetRoot, stagedRoot: stagedRoot, files: fileList,
                                       previous: previousFiles, retained: retained, requester: @information.fullVersionName)
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        # Inspect the selected release and the incoming files after stripping.
        # Example: an additional Python version has no previous record to compare.
        private def compareInstalledLibraries(targetRoot : String, stagedRoot : String, previousFiles, fileList : Array(String),
                                              preserveLibtoolArchives : Bool)
            guard = Software::SecurityMetadata::MountGuard.new(root: targetRoot, reportSkippedMounts: false)
            installed = Array(String).new

            previousFiles.each_value do |file|
                if file.installationPass && file.installationPass != CommandLine::Default::FinalInstallationPass
                    next
                end

                path = Core::LibraryDependencies.resolveTargetFile(root: targetRoot, path: file.path, followFinalLink: false)

                if path && guard.allowsMetadata?(path: path)
                    installed << path
                end
            end

            incoming = fileList.select do |entry|
                installableStagedEntry?(entry: entry, preserveLibtoolArchives: preserveLibtoolArchives)
            end

            restarts = targetRoot == "/" ? Ism.libraryRestarts : nil
            missing = Core::LibraryDependencies.compareSonames(installed: installed, incoming: incoming, restarts: restarts)

            if missing.empty?
                return
            end

            recordRetiringLibraries(targetRoot: targetRoot, stagedRoot: stagedRoot, previousFiles: previousFiles,
                                    incoming: incoming, missing: missing)
        rescue exception : IO::Error
            # Without a complete comparison, leave old entries in place.
            Ism.retiringLibraries.clear
            Ism.libraryInspectionIncomplete = true
        end

        # Associate the old runtime links and their targets with the missing SONAME.
        # Example: keep both libdemo.so.1 and libdemo.so.1.2 until the last client migrates.
        private def recordRetiringLibraries(targetRoot : String, stagedRoot : String, previousFiles, incoming, missing)
            staged = incoming.map { |entry| entry.lchop(stagedRoot) }.to_set

            previousFiles.each_value do |file|
                if file.installationPass != CommandLine::Default::FinalInstallationPass || file.path.starts_with?("/etc/")
                    next
                end

                target = Core::LibraryDependencies.resolveTargetFile(root: targetRoot, path: file.path)
                identity = missing[target]?

                if !identity || !target
                    next
                end

                name = identity.first

                if staged.includes?(file.path)
                    # A development link such as libdemo.so may point to the new ABI.
                    # Never publish a different ABI over the old library or its runtime name.
                    if File.basename(file.path) == name || !File.symlink?(File.join(targetRoot, file.path.lchop('/')))
                        raise ArgumentError.new(CommandLine::Default::LibraryReplacementConflict % file.path)
                    end
                else
                    Ism.retiringLibraries[file.path] = name
                end
            end
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        # Loads paths from an earlier installation of this same version.
        # Example: reinstalling example-1.0 preserves the ownership of its existing binary.
        # A pending retry may already have a partial incoming record.
        private def previousInstalledFiles(replaced : Software::Information?)
            records = Hash(String, Software::Information::InstalledFile).new

            if replaced
                replaced.installedFiles.each do |file|
                    records[file.path] = file
                end
            end

            if File.exists?(@information.installedFilePath)
                previous = Software::Information.loadConfiguration(path: @information.installedFilePath)

                previous.installedFiles.each do |file|
                    records[file.path] = file
                end
            end

            return records
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        # Captures the final installed files after stripping and post-installation changes.
        # Example: if a deploy hook rewrites a file, the new contents are hashed.
        private def captureInstalledFiles(installedPaths : Hash(String, String)) : Array(Software::Information::InstalledFile)
            records = Array(Software::Information::InstalledFile).new

            installedPaths.each do |recordedPath, installedPath|
                if record = Software::Information::InstalledFile.capture(path: recordedPath, installedPath: installedPath)
                    records << record
                end
            end

            return records
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        def kernelSourcesArchitecturePath : String
            return "#{kernelSourcesPath}arch/"
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        def kernelKconfigFilePath : String
            return "#{kernelSourcesPath}Kconfig"
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        def kernelArchitectureKconfigFilePath : String
            return "#{kernelSourcesArchitecturePath}Kconfig"
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        def kernelConfigFilePath : String
            return "#{kernelSourcesPath}.config"
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        def kernelOptionsDatabasePath : String
            return "#{Ism.settings.rootPath}#{ISM::Path::KernelOptionsDirectory}#{mainKernelName}"
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        # Refreshes the option database using the same source reader as the solver.
        # Example: USB_CAMERA records its full USB && (PCI || OF) expression.
        def updateKernelOptionsDatabase
            ISM::Core::Notification.updateKernelOptionsDatabase(Ism.selectedKernel(identityOnly: true))
            catalog = ISM::KernelOptionCatalog.new(root: kernelSourcesPath, architecture: Ism.kernelConfigurationArchitecture)

            # All options in this catalogue share the same destination.
            databasePath = kernelOptionsDatabasePath
            makeDirectoryNoChroot(path: databasePath)

            # Let the signal handler run even during a long sequence of local writes.
            writtenOptions = 0

            catalog.definitions.each_key do |name|
                if writtenOptions == Default::KernelOptionYieldInterval
                    Fiber.yield
                    writtenOptions = 0
                end
                option = ISM::KernelOption.new(name: name,
                                               description: catalog.description(name: name),
                                               tristate: catalog.modular?(name: name),
                                               dependencyExpression: catalog.promptConditions(name: name) || "")
                option.writeConfiguration(path: "#{databasePath}/#{name}.inf")
                writtenOptions += 1
            end

            rescue exception
                ISM::Error.report(exception, information.colouredFullVersionName)
        end

        def recordNeededKernelOptions
            ISM::Core::Notification.recordNeededKernelOptions
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end
        
        # The final SystemBase deploy requests removal. Pass1 and Pass2 leave the tools available.
        protected def cleanCrossToolchain
            if @removeCrossToolchain
                Core::Notification.runningSubProcess(Core::Notification::Default::RemoveCrossToolchainText)
                Ism.removeCrossToolchain
                @removeCrossToolchain = false
            end
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        def clean
            ISM::Core::Notification.clean(@information)
            cleanCrossToolchain

            cleanWorkDirectoryPath
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        def cleanWorkDirectoryPath
            Core::Security.runAsSuperUser {
                if Dir.exists?(workPathNoChroot)
                    deleteDirectoryNoChroot(workPathNoChroot)
                end
            }

            makeDirectoryNoChroot(workPathNoChroot)

            rescue exception
                ISM::Error.report(exception, information.colouredFullVersionName)
        end

        def showInformations
            puts
            ISM::Core::Notification.informationsTitle(@information.name,@information.version)
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        def option(name : String) : Bool
            return @information.option(name)
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        def dependency(fullName : String) : Software::Information
            @information.dependencies(unsorted: true).each do |entry|
                if entry.fullName == fullName
                    return entry.information
                end
            end

            return Software::Information.new

            rescue exception
                ISM::Error.report(exception, information.colouredFullVersionName)
        end

        def isGreatestVersion : Bool
            return Ism.softwareIsGreatestVersion(@information)
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        def majorVersion : Int32
            return SemanticVersion.parse(@information.version).major
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        def minorVersion : Int32
            return SemanticVersion.parse(@information.version).minor
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        def patchVersion : Int32
            return SemanticVersion.parse(@information.version).patch
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        #Internal use only
        def dependencyVersion(fullName : String) : SemanticVersion
            return SemanticVersion.parse(dependency(fullName).version)
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        #Internal use only
        def dependencyMajorVersion(fullName : String) : Int32
            return SemanticVersion.parse(dependency(fullName).version).major
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        #Internal use only
        def dependencyMinorVersion(fullName : String) : Int32
            return SemanticVersion.parse(dependency(fullName).version).minor
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        #Internal use only
        def dependencyPatchVersion(fullName : String) : Int32
            return SemanticVersion.parse(dependency(fullName).version).patch
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        def softwareVersion(fullName : String) : SemanticVersion
            # Keep provider moves aligned with an explicitly pinned addition.
            additions = @additions.select { |entry| entry.fullName == fullName }

            if additions.size == 1
                return SemanticVersion.parse(additions.first.version)
            end

            if @information.dependencies(unsorted: true).any? { |entry| entry.fullName == fullName}
                return dependencyVersion(fullName)
            else
                return SemanticVersion.parse(Ism.getSoftwareInformation(fullName).version)
            end

            rescue exception
                ISM::Error.report(exception, information.colouredFullVersionName)
        end

        def softwareMajorVersion(fullName : String) : Int32
            if @information.dependencies(unsorted: true).any? { |entry| entry.fullName == fullName}
                return dependencyMajorVersion(fullName)
            else
                return SemanticVersion.parse(Ism.getSoftwareInformation(fullName).version).major
            end

            rescue exception
                ISM::Error.report(exception, information.colouredFullVersionName)
        end

        def softwareMinorVersion(fullName : String) : Int32
            if @information.dependencies(unsorted: true).any? { |entry| entry.fullName == fullName}
                return dependencyMinorVersion(fullName)
            else
                return SemanticVersion.parse(Ism.getSoftwareInformation(fullName).version).minor
            end

            rescue exception
                ISM::Error.report(exception, information.colouredFullVersionName)
        end

        def softwarePatchVersion(fullName : String) : Int32
            if @information.dependencies(unsorted: true).any? { |entry| entry.fullName == fullName}
                return dependencyPatchVersion(fullName)
            else
                return SemanticVersion.parse(Ism.getSoftwareInformation(fullName).version).patch
            end

            rescue exception
                ISM::Error.report(exception, information.colouredFullVersionName)
        end

        def softwareIsInstalled(softwareName : String) : Bool
            return Ism.softwareAnyVersionInstalled(softwareName)
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        def architecture(architecture : String) : Bool
            return Ism.settings.systemTargetArchitecture == architecture
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        def kernelSelected : Bool
            return kernelIsSelected
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        def showInfo(message : String)
            ISM::Core::Notification.information(message)
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        def showInfoCode(message : String)
            ISM::Core::Notification.informationCode(message)
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        def component(name : String) : String
            key = "Component:#{name}"
            Ism.registry.validate(key)
            selected = Ism.registry.choices(key)

            unless selected.size == 1
                raise ArgumentError.new("Expected one provider for #{name}")
            end
            selected.first.split(':').last
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

    end

end
