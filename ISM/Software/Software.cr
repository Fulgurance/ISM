module ISM

    class Software

        module Default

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

            ChrootOwnershipRequiresOfflineRoot = "Chroot ownership setup requires an offline target root"
            PythonCommandFormat = "%s %s"
            PythonPipCommandFormat = "%s -m pip %s"

            OtherVersionFileConflict = "Cannot install %s. The path %s belongs to another installed version and the staged entry differs."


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
            PatchesDirectoryName = "Patches/"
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

        delegate version, name, versionName, passEnabled, to: @information

        delegate mainKernelHeadersName, mainKernelName, mainKernelVersion,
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
        property additions : Array(String)
        property additionsPublicKeys : Array(String)

        def initialize(informationPath : String)
            @information = Software::Information.loadConfiguration(informationPath)
            @mainSourceDirectoryName = Default::SourcesDirectoryName
            @buildDirectory = false
            @buildDirectoryNames = { Default::MainBuildDirectoryEntry => "mainBuild" }
            @additions = Array(String).new
            @additionsPublicKeys = Array(String).new
        end

        #Special function to improve performance (Internal use only)
        def changeFileModeNoChroot(path : String, mode : String)
            Core::Security.changeFileMode(path,mode)
        end

        #Special function to improve performance (Internal use only)
        def changeFileOwnerNoChroot(path : String, user : String, group : String)
            Core::Security.changeFileOwner(path,user,group)
        end

        def systemId : String
            return Core::Security::Default::Id.to_s
        end

        def recordCrossToolchainAsFullyBuilt
            Ism.systemInformation.setCrossToolchainFullyBuilt(true)
            @finishBootstrapSecurityMaps = true
            @removeCrossToolchain = File.realpath(Ism.settings.rootPath) != "/"
        end

        def recordHandleChroot
            Ism.systemInformation.setHandleChroot(true)
        end

        #Special function to improve performance (Internal use only)
        def workDirectoryPathNoChroot : String
            return "#{Ism.settings.sourcesPath}#{@information.port}/#{@information.name}/#{@information.version}"
        end

        #Special function to improve performance (Internal use only)
        def mainWorkDirectoryPathNoChroot : String
            return "#{workDirectoryPathNoChroot}/#{@mainSourceDirectoryName}"
        end

        #Special function to improve performance (Internal use only)
        def buildDirectoryPathNoChroot(entry = Default::MainBuildDirectoryEntry) : String
            return "#{mainWorkDirectoryPathNoChroot}/#{@buildDirectory ? @buildDirectoryNames[entry] : ""}"
        end

        #Special function to improve performance (Internal use only)
        def builtSoftwareDirectoryPathNoChroot : String
            return "#{Ism.settings.rootPath}#{@information.builtSoftwareDirectoryPath}"
        end

        def workDirectoryPath : String
            return Ism.targetSystemInformation.handleChroot ? "/#{ISM::Path::SourcesDirectory}#{@information.port}/#{@information.name}/#{@information.version}" : "#{Ism.settings.sourcesPath}#{@information.port}/#{@information.name}/#{@information.version}"
        end

        def mainWorkDirectoryPath : String
            return "#{workDirectoryPath}/#{@mainSourceDirectoryName}"
        end

        def buildDirectoryPath(entry = Default::MainBuildDirectoryEntry) : String
            return "#{mainWorkDirectoryPath}/#{@buildDirectory ? @buildDirectoryNames[entry] : ""}"
        end

        def builtSoftwareDirectoryPath : String
            return Ism.targetSystemInformation.handleChroot ? "/#{@information.builtSoftwareDirectoryPath}" : "#{Ism.settings.rootPath}#{@information.builtSoftwareDirectoryPath}"
        end

        def directoryContent(path : String, matchHidden = false) : Array(String)
            path = "#{path}/*"

            fileList = Dir.glob((Ism.targetSystemInformation.handleChroot ? "#{Ism.settings.rootPath}#{path}" : path), match: (matchHidden ? File::MatchOptions.glob_default : File::MatchOptions::None))

            return fileList.map { |file| (Ism.targetSystemInformation.handleChroot ? file[(Ism.settings.rootPath.size-1)..-1] : file)}

            rescue exception
                ISM::Error.show(className: "ISM::Software #{information.colouredFullVersionName}",
                                functionName: "directoryContent",
                                errorTitle: "Execution failure",
                                error: "Failed to execute the function",
                                exception: exception)
        end

        def recordSelectedKernel
            settingInformation = Software::Information.loadConfiguration(@information.settingsFilePath)

            settingInformation.uniqueDependencies.each do |uniqueDependency|
                uniqueDependency.each do |entry|

                    if settingInformation.uniqueDependencyIsEnabled(entry)

                        settingInformation.dependencies(allowDeepSearch: true).each do |dependency|
                            if dependency.fullName.downcase == entry.downcase

                                needUpdateKernelFile = false

                                if selectedKernel.isValid
                                    installedVersion = SemanticVersion.parse(Ism.mainKernelVersion)
                                    availableVersion = SemanticVersion.parse(Ism.getSoftwareInformation(entry).version)

                                    if selectedKernel.fullName.downcase == entry.downcase && availableVersion > installedVersion
                                        needUpdateKernelFile = true
                                    end
                                else
                                    needUpdateKernelFile = true
                                end

                                #Record kernel as default if it's a newer version of the selected one OR if none are selected
                                if needUpdateKernelFile
                                    dependency.information.writeConfiguration("#{Ism.settings.rootPath}#{Path::SettingsDirectory}#{Filename::SelectedKernel}")
                                end

                            end
                        end

                    end
                end
            end

            rescue exception
                ISM::Error.show(className: "ISM::Software #{information.colouredFullVersionName}",
                                functionName: "recordSelectedKernel",
                                errorTitle: "Execution failure",
                                error: "Failed to execute the function",
                                exception: exception)
        end

        def updateKernelSymlinks

            #Create/Update symlinks if needed
            if !kernelIsSelected || isCurrentKernel
                #Make link for the current running kernel sources
                makeLink(   target: "#{@information.versionName.downcase}",
                            path:   "#{builtSoftwareDirectoryPathNoChroot}#{Ism.settings.rootPath}/usr/src/main-kernel-sources",
                            type:   :symbolicLinkByOverwrite)

                #Make link for the current running kernel source headers
                makeLink(   target: "#{@information.name.downcase}-headers-#{@information.version.downcase}",
                            path:   "#{builtSoftwareDirectoryPathNoChroot}#{Ism.settings.rootPath}/usr/src/main-kernel-sources-headers",
                            type:   :symbolicLinkByOverwrite)

                #Make link for the current kernel documentation
                makeLink(   target: "../../src/main-kernel-sources/Documentation",
                            path:   "#{builtSoftwareDirectoryPathNoChroot}#{Ism.settings.rootPath}/usr/share/doc/main-kernel-sources-documentation",
                            type:   :symbolicLinkByOverwrite)

                #Generate symlinks of the current kernel headers to /usr/include
                headerPath = "#{builtSoftwareDirectoryPathNoChroot}#{Ism.settings.rootPath}/usr/src/main-kernel-sources-headers/"
                headerDirectories = Dir.children(headerPath)#.select { |entry| File.directory?("#{headerPath}/#{entry}") } >>> NEED PATCH

                headerDirectories.each do |headerDirectory|
                    makeLink(   target: "../src/main-kernel-sources-headers/#{headerDirectory}",
                                path:   "#{builtSoftwareDirectoryPathNoChroot}#{Ism.settings.rootPath}/usr/include/#{headerDirectory}",
                                type:   :symbolicLinkByOverwrite)
                end
            end

            rescue exception
                ISM::Error.show(className: "ISM::Software #{information.colouredFullVersionName}",
                                functionName: "updateKernelSymlinks",
                                errorTitle: "Execution failure",
                                error: "Failed to execute the function",
                                exception: exception)
        end

        def prepareKernelSourcesInstallation
            makeDirectoryNoChroot("#{builtSoftwareDirectoryPathNoChroot}#{Ism.settings.rootPath}/usr/src/")
            makeDirectoryNoChroot("#{builtSoftwareDirectoryPathNoChroot}#{Ism.settings.rootPath}/usr/share/doc/")
            makeDirectoryNoChroot("#{builtSoftwareDirectoryPathNoChroot}#{Ism.settings.rootPath}/usr/include")

            #Install the kernel sources
            moveFileNoChroot(   path:       "#{workDirectoryPathNoChroot}/Sources",
                                newPath:    "#{builtSoftwareDirectoryPathNoChroot}#{Ism.settings.rootPath}/usr/src/#{@information.versionName.downcase}")

            #Generate headers
            makeSource( arguments:   "clean",
                        path: "#{builtSoftwareDirectoryPath}#{Ism.settings.rootPath}/usr/src/#{@information.versionName.downcase}")

            makeSource( arguments:  "headers",
                        path: "#{builtSoftwareDirectoryPath}#{Ism.settings.rootPath}/usr/src/#{@information.versionName.downcase}")

            #Make a copy of the headers for the system
            copyDirectoryNoChroot(  path:       "#{builtSoftwareDirectoryPathNoChroot}#{Ism.settings.rootPath}/usr/src/#{@information.versionName.downcase}/usr/include",
                                    targetPath: "#{builtSoftwareDirectoryPathNoChroot}#{Ism.settings.rootPath}/usr/src/#{@information.name.downcase}-headers-#{@information.version.downcase}")

            updateKernelSymlinks

            rescue exception
                ISM::Error.show(className: "ISM::Software #{information.colouredFullVersionName}",
                                functionName: "prepareKernelSourcesInstallation",
                                errorTitle: "Execution failure",
                                error: "Failed to execute the function",
                                exception: exception)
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
                                errorTitle: "Execution failure",
                                error: "Failed to execute the function",
                                failedProcess: process)
            end
        end

        # Internal use only
        def prepareChrootProc
            ISM::Core::Notification.prepareChrootProc

            requestedCommands = "/usr/bin/mount --types proc /proc #{Ism.settings.rootPath}/proc"

            process = Ism.runSystemCommand( command: requestedCommands,
                                            viaChroot: false,
                                            asRoot: true)

            if !process.success?
                ISM::Error.show(className: "ISM::Software #{information.colouredFullVersionName}",
                                functionName: "prepareChrootProc",
                                errorTitle: "Execution failure",
                                error: "Failed to execute the function",
                                failedProcess: process)
            end
        end

        # Internal use only
        def prepareChrootSys
            ISM::Core::Notification.prepareChrootSys

            requestedCommands = "/usr/bin/mount --rbind /sys #{Ism.settings.rootPath}/sys"

            process = Ism.runSystemCommand( command: requestedCommands,
                                            viaChroot: false,
                                            asRoot: true)

            if !process.success?
                ISM::Error.show(className: "ISM::Software #{information.colouredFullVersionName}",
                                functionName: "prepareChrootSys",
                                errorTitle: "Execution failure",
                                error: "Failed to execute the function",
                                failedProcess: process)
            end
        end

        # Internal use only
        def prepareChrootDev
            ISM::Core::Notification.prepareChrootDev

            requestedCommands = "/usr/bin/mount --rbind /dev #{Ism.settings.rootPath}/dev"

            process = Ism.runSystemCommand( command: requestedCommands,
                                            viaChroot: false,
                                            asRoot: true)

            if !process.success?
                ISM::Error.show(className: "ISM::Software #{information.colouredFullVersionName}",
                                functionName: "prepareChrootDev",
                                errorTitle: "Execution failure",
                                error: "Failed to execute the function",
                                failedProcess: process)
            end
        end

        # Internal use only
        def prepareChrootRun
            ISM::Core::Notification.prepareChrootRun

            requestedCommands = "/usr/bin/mount --bind /run #{Ism.settings.rootPath}/run"

            process = Ism.runSystemCommand( command: requestedCommands,
                                            viaChroot: false,
                                            asRoot: true)

            if !process.success?
                ISM::Error.show(className: "ISM::Software #{information.colouredFullVersionName}",
                                functionName: "prepareChrootRun",
                                errorTitle: "Execution failure",
                                error: "Failed to execute the function",
                                failedProcess: process)
            end
        end

        # Internal use only
        def prepareChrootNetwork
            ISM::Core::Notification.prepareChrootNetwork

            requestedCommands = "/usr/bin/cp --dereference /etc/resolv.conf #{Ism.settings.rootPath}/etc/resolv.conf"

            process = Ism.runSystemCommand( command: requestedCommands,
                                            viaChroot: false,
                                            asRoot: true)

            if !process.success?
                ISM::Error.show(className: "ISM::Software #{information.colouredFullVersionName}",
                                functionName: "prepareChrootRun",
                                errorTitle: "Execution failure",
                                error: "Failed to execute the function",
                                failedProcess: process)
            end
        end

        def prepareChrootFileSystem
            ISM::Core::Security.unlockSystemAccess(commandLine: Ism)

            setupChrootPermissions
            applyBootstrapSecurityMaps(deferUnavailableAccounts: true)
            prepareChrootProc
            prepareChrootSys
            prepareChrootDev
            prepareChrootRun
            prepareChrootNetwork

            ISM::Core::Security.lockSystemAccess(commandLine: Ism)

            rescue exception
                ISM::Error.show(className: "ISM::Software #{information.colouredFullVersionName}",
                                functionName: "prepareChrootFileSystem",
                                errorTitle: "Execution failure",
                                error: "Failed to execute the function",
                                exception: exception)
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
        end

        def setup
        end

        def download
            ISM::Core::Notification.download(@information)

            cleanWorkDirectoryPath

            downloadSources
            downloadSourcesSha512
            downloadSourcesSignature
            downloadSourcesPublicKey

            if !@additions.empty?
                downloadAdditions
            end

            rescue exception
                ISM::Error.show(className: "ISM::Software #{information.colouredFullVersionName}",
                                functionName: "download",
                                errorTitle: "Execution failure",
                                error: "Failed to execute the function",
                                exception: exception)
        end

        def downloadAdditions
            ISM::Core::Notification.downloadAdditions

            downloadAdditionalSources
            downloadAdditionalSourcesSha512
            downloadAdditionalSourcesSignature
            downloadAdditionalSourcesPublicKey

            rescue exception
                ISM::Error.show(className: "ISM::Software #{information.colouredFullVersionName}",
                                functionName: "downloadAdditions",
                                errorTitle: "Execution failure",
                                error: "Failed to execute the function",
                                exception: exception)
        end

        def downloadAdditionalSources
            @additions.each do |link|
                archiveName = link.lchop(link[0..link.rindex("/")]).gsub(Default::ArchiveExtensionName,"")

                downloadFile(   link,
                                archiveName,
                                Default::ArchiveExtensionName)
            end

            rescue exception
                ISM::Error.show(className: "ISM::Software #{information.colouredFullVersionName}",
                                functionName: "downloadAdditionalSources",
                                errorTitle: "Execution failure",
                                error: "Failed to execute the function",
                                exception: exception)
        end

        def downloadAdditionalSourcesSha512
            @additions.each do |link|
                fileName = link.lchop(link[0..link.rindex("/")]).gsub(Default::ArchiveExtensionName,"")
                sha512Link = "#{link.gsub(Default::ArchiveExtensionName,"")}#{Default::ArchiveSha512ExtensionName}"

                downloadFile(   sha512Link,
                                fileName,
                                Default::ArchiveSha512ExtensionName)
            end

            rescue exception
                ISM::Error.show(className: "ISM::Software #{information.colouredFullVersionName}",
                                functionName: "downloadAdditionalSourcesSha512",
                                errorTitle: "Execution failure",
                                error: "Failed to execute the function",
                                exception: exception)
        end

        def downloadAdditionalSourcesSignature
            @additions.each do |link|
                fileName = link.lchop(link[0..link.rindex("/")]).gsub(Default::ArchiveExtensionName,"")
                signatureLink = "#{link.gsub(Default::ArchiveExtensionName,"")}#{Default::ArchiveSignatureExtensionName}"

                downloadFile(   signatureLink,
                                fileName,
                                Default::ArchiveSignatureExtensionName)
            end

            rescue exception
                ISM::Error.show(className: "ISM::Software #{information.colouredFullVersionName}",
                                functionName: "downloadAdditionalSourcesSignature",
                                errorTitle: "Execution failure",
                                error: "Failed to execute the function",
                                exception: exception)
        end

        def downloadAdditionalSourcesPublicKey
            @additionsPublicKeys.each_with_index do |link, index|
                additionLink = @additions[index]
                fileName = additionLink.lchop(additionLink[0..additionLink.rindex("/")]).gsub(Default::ArchiveExtensionName,"")

                downloadFile(   link,
                                fileName,
                                Default::PublicKeyExtensionName)
            end

            rescue exception
                ISM::Error.show(className: "ISM::Software #{information.colouredFullVersionName}",
                                functionName: "downloadAdditionalSourcesSignature",
                                errorTitle: "Execution failure",
                                error: "Failed to execute the function",
                                exception: exception)
        end

        def downloadSources
            downloadFile(   @information.sourcesLink,
                            Default::SourcesArchiveBaseName,
                            Default::ArchiveExtensionName)

            rescue exception
                ISM::Error.show(className: "ISM::Software #{information.colouredFullVersionName}",
                                functionName: "downloadSources",
                                errorTitle: "Execution failure",
                                error: "Failed to execute the function",
                                exception: exception)
        end

        def downloadSourcesSha512
            downloadFile(   @information.sourcesSha512Link,
                            Default::SourcesArchiveBaseName,
                            Default::ArchiveSha512ExtensionName)

            rescue exception
                ISM::Error.show(className: "ISM::Software #{information.colouredFullVersionName}",
                                functionName: "downloadSourcesSha512",
                                errorTitle: "Execution failure",
                                error: "Failed to execute the function",
                                exception: exception)
        end

        def downloadSourcesSignature
            downloadFile(   @information.sourcesSignatureLink,
                            Default::SourcesArchiveBaseName,
                            Default::ArchiveSignatureExtensionName)

            rescue exception
                ISM::Error.show(className: "ISM::Software #{information.colouredFullVersionName}",
                                functionName: "downloadSourcesSha512",
                                errorTitle: "Execution failure",
                                error: "Failed to execute the function",
                                exception: exception)
        end

        def downloadSourcesPublicKey
            downloadFile(   @information.sourcesPublicKeyLink,
                            Default::SourcesPublicKeyBaseFileName,
                            Default::PublicKeyExtensionName)

            rescue exception
                ISM::Error.show(className: "ISM::Software #{information.colouredFullVersionName}",
                                functionName: "downloadSourcesPublicKey",
                                errorTitle: "Execution failure",
                                error: exception.message || ISM::Software::Default::CouldNotLoadTheAcceptedSourcePublicKeyText,
                                exception: exception)
        end


        # Downloads into a temporary file and publishes it only after a complete response.
        # Example: a failed Sources.tar.xz transfer leaves any existing archive in place.
        def downloadFile(link : String, filename : String, fileExtensionName : String)
            source = downloadSourceUri(link: link)
            fileName = "#{filename}#{fileExtensionName}"
            displayName = DownloadDisplayName.new(name: filename, extension: fileExtensionName)
            directory = workDirectoryPathNoChroot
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
        end

        # Restricts requests and redirects to the protocols handled by HTTP::Client.
        # Example: a redirect to file:///tmp/archive is rejected.
        private def validateDownloadUri(uri : URI)
            host = uri.host

            if !host || host.empty? || !{"http", "https"}.includes?(uri.scheme)
                raise ArgumentError.new(ISM::Software::Default::ExpectedAnHttpOrHttpsDownloadUrlText)
            end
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
                result = LibCrypto.x509_verify_cert(store)
                data.as(Int32*).value = LibCrypto.x509_store_ctx_get_error(store)
                result
            }, verificationCode.as(Void*))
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
        end

        # Redraws the progress line using the terminal size at the time of the update.
        # Example: narrowing the terminal removes the mirror address first.
        private def showDownloadProgress(displayName : DownloadDisplayName, uri : URI, total : UInt64,
                                         length : UInt64? = nil, speed : Int64? = nil, complete = false)
            progress = downloadProgressLabel(total: total, length: length, complete: complete)
            line = formatDownloadProgress(displayName: displayName, location: downloadLocation(uri: uri),
                                          size: total.humanize_bytes(unit_separator: " "), progress: progress,
                                          speed: speed, columns: downloadTerminalColumns)
            STDOUT.print("\r\e[2K#{line}")

            if complete
                STDOUT.puts
            end

            STDOUT.flush
        end

        # Measures the controlling terminal even when the task's stdout is captured.
        # Example: a task in a 60-column terminal still gets 60 through /dev/tty.
        private def downloadTerminalColumns : Int32
            dimensions = IO::Memory.new
            status = File.open("/dev/tty") do |terminal|
                Process.run(command: "stty", args: ["size"], input: terminal, output: dimensions,
                            error: Process::Redirect::Close)
            end

            if status.success?
                columns = dimensions.to_s.split.last?.try { |value| value.to_i? }

                if columns && columns > 0
                    return columns
                end
            end

            return 80

            rescue IO::Error
                return 80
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
                return truncateDownloadLabel(text: progress, width: width).colorize(ISM::Core::Colour::Default::Green).toggle(true).to_s
            end

            labelWidth = width - detailsWidth - 3

            if !rate.empty?
                labelWidth -= rate.size + 3
            end

            nameWidth = downloadLabelWidth(text: name) + downloadLabelWidth(text: extension)
            addressWidth = labelWidth - nameWidth - 3
            paintedName = formatDownloadName(name: name, extension: extension, width: labelWidth)
            marker = "| ".colorize(ISM::Core::Colour::Default::Green).toggle(true)
            status = progress.colorize(ISM::Core::Colour::Default::Green).toggle(true)
            text = String::Builder.new
            text << indentation << marker << paintedName << " [" << size << ", " << status << ']'

            if !rate.empty?
                openingBrace = "{".colorize(ISM::Core::Colour::Default::Green).toggle(true)
                closingBrace = "}".colorize(ISM::Core::Colour::Default::Green).toggle(true)
                text << ' ' << openingBrace << rate << closingBrace
            end

            if addressWidth >= 8 && !address.empty?
                shownAddress = truncateDownloadLabel(text: address, width: addressWidth)
                text << " (" << shownAddress.colorize(ISM::Core::Colour::Default::Magenta).toggle(true) << ')'
            end

            return text.to_s
        end

        # Keeps the original extension colour when space allows the extension to fit.
        # Example: Sources.tar.xz can shorten to S….tar.xz.
        private def formatDownloadName(name : String, extension : String, width : Int32) : String
            extensionWidth = downloadLabelWidth(text: extension)

            if extensionWidth + 2 <= width
                shownName = truncateDownloadLabel(text: name, width: width - extensionWidth)
                return "#{shownName}#{extension.colorize(ISM::Core::Colour::Default::FileExtension).toggle(true)}"
            end

            return truncateDownloadLabel(text: "#{name}#{extension}", width: width)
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
        end

        # Budgets two columns for non-ASCII graphemes so wide names have room.
        # Example: a wide CJK character is kept intact when truncating.
        private def downloadLabelWidth(text : String) : Int32
            return text.each_grapheme.sum { |grapheme| downloadGraphemeWidth(text: grapheme.to_s) }
        end

        # Estimates one grapheme's display width without including ANSI colour sequences.
        # Example: an ASCII letter occupies one column.
        private def downloadGraphemeWidth(text : String) : Int32
            if text.ascii_only?
                return 1
            end

            return 2
        end

        # Truncates at a grapheme boundary and leaves space for a visible ellipsis.
        # Example: truncating "Sources" to four columns gives "So…".
        private def truncateDownloadLabel(text : String, width : Int32) : String
            if downloadLabelWidth(text: text) <= width
                return text
            end

            if width <= 0
                return ""
            end

            if width == 1
                return "."
            end

            available = width - 2

            String.build do |output|
                text.each_grapheme do |grapheme|
                    segment = grapheme.to_s
                    columns = downloadGraphemeWidth(text: segment)

                    if columns > available
                        break
                    end

                    output << segment
                    available -= columns
                end

                output << "…"
            end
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
        end

        # Shows the remote host and path without URL credentials or query parameters.
        # Example: a signed mirror URL is reported as mirror.example/archive.tar.xz.
        private def downloadLocation(uri : URI) : String
            return "#{uri.host}#{uri.path}"
        end

        def getFileContent(filePath : String) : String
            content = File.read(filePath)

            return content

            rescue exception
                ISM::Error.show(className: "ISM::Software #{information.colouredFullVersionName}",
                                functionName: "getFileContent",
                                errorTitle: "Execution failure",
                                error: "Failed to execute the function",
                                exception: exception)
        end

        def check
            ISM::Core::Notification.check(@information)

            checkSourcesAuthenticity

            rescue exception
                ISM::Error.show(className: "ISM::Software #{information.colouredFullVersionName}",
                                functionName: "check",
                                errorTitle: "Execution failure",
                                error: "Failed to execute the function",
                                exception: exception)
        end

        def checkSourcesIntegrity
            ISM::Core::Notification.checkIntegrity

            checkSourcesSha512

            if !@additions.empty?
                checkAdditionsSha512
            end

            rescue exception
                ISM::Error.show(className: "ISM::Software #{information.colouredFullVersionName}",
                                functionName: "checkSourcesIntegrity",
                                errorTitle: "Execution failure",
                                error: "Failed to execute the function",
                                exception: exception)
        end

        def checkSourcesAuthenticity
            ISM::Core::Notification.checkAuthenticity

            checkSourcesSignature

            if !@additions.empty?
                checkAdditionsSignature
            end

            rescue exception
                ISM::Error.show(className: "ISM::Software #{information.colouredFullVersionName}",
                                functionName: "checkSourcesAuthenticity",
                                errorTitle: "Execution failure",
                                error: "Failed to execute the function",
                                exception: exception)
        end

        def checkSourcesSha512
            ISM::Core::Notification.checkIntegrityFile("#{Default::SourcesArchiveName}")

            checkIntegrity( archive:    "#{workDirectoryPathNoChroot}/#{Default::SourcesArchiveName}",
                            sha512:     getFileContent("#{workDirectoryPathNoChroot}/#{Default::SourcesSha512ArchiveName}").strip)

            rescue exception
                ISM::Error.show(className: "ISM::Software #{information.colouredFullVersionName}",
                                functionName: "checkSourcesSha512",
                                errorTitle: "Execution failure",
                                error: "Failed to execute the function",
                                exception: exception)
        end

        def checkSourcesSignature
            ISM::Core::Notification.checkAuthenticityFile("#{Default::SourcesArchiveName}")

            checkAuthenticity(  archive:            "#{workDirectoryPathNoChroot}/#{Default::SourcesArchiveName}",
                                archiveSha512:      "#{workDirectoryPathNoChroot}/#{Default::SourcesSha512ArchiveName}",
                                archiveSignature:   "#{workDirectoryPathNoChroot}/#{Default::SourcesSignatureArchiveName}",
                                publicSignature:    "#{workDirectoryPathNoChroot}/#{Default::SourcesPublicKeyFileName}")

            rescue exception
                ISM::Error.show(className: "ISM::Software #{information.colouredFullVersionName}",
                                functionName: "checkSourcesSignature",
                                errorTitle: "Execution failure",
                                error: "Failed to execute the function",
                                exception: exception)
        end

        def checkAdditionsSha512
            @additions.each do |link|
                archiveName = link.lchop(link[0..link.rindex("/")]).gsub(Default::ArchiveExtensionName,"")

                ISM::Core::Notification.checkIntegrityFile("#{archiveName}#{Default::ArchiveExtensionName}")

                checkIntegrity( archive:    "#{workDirectoryPathNoChroot}/#{archiveName}#{Default::ArchiveExtensionName}",
                                sha512:     getFileContent("#{workDirectoryPathNoChroot}/#{archiveName}#{Default::ArchiveSha512ExtensionName}").strip)
            end

            rescue exception
                ISM::Error.show(className: "ISM::Software #{information.colouredFullVersionName}",
                                functionName: "checkAdditionsSha512",
                                errorTitle: "Execution failure",
                                error: "Failed to execute the function",
                                exception: exception)
        end

        def checkAdditionsSignature
            @additions.each do |link|
                fileName = link.lchop(link[0..link.rindex("/")]).gsub(Default::ArchiveExtensionName,"")

                ISM::Core::Notification.checkAuthenticityFile("#{fileName}#{Default::ArchiveExtensionName}")

                checkAuthenticity(  archive:            "#{workDirectoryPathNoChroot}/#{fileName}#{Default::ArchiveExtensionName}",
                                    archiveSha512:      "#{workDirectoryPathNoChroot}/#{fileName}#{Default::ArchiveSha512ExtensionName}",
                                    archiveSignature:   "#{workDirectoryPathNoChroot}/#{fileName}#{Default::ArchiveSignatureExtensionName}",
                                    publicSignature:    "#{workDirectoryPathNoChroot}/#{fileName}#{Default::PublicKeyExtensionName}")
            end

            rescue exception
                ISM::Error.show(className: "ISM::Software #{information.colouredFullVersionName}",
                                functionName: "checkAdditionsSignature",
                                errorTitle: "Execution failure",
                                error: "Failed to execute the function",
                                exception: exception)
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
                ISM::Error.show(className: "ISM::Software #{information.colouredFullVersionName}",
                                functionName: "checkIntegrity",
                                errorTitle: "Execution failure",
                                error: "Failed to execute the function",
                                exception: exception)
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
        end

        def extract
            ISM::Core::Notification.extract(@information)

            extractSources

            if !@additions.empty?
                extractAdditions
            end

            #Copy of the current available patches from the port
            if Dir.exists?("#{@information.mainDirectoryPath}/#{Default::PatchesDirectoryName}")
                copyDirectoryNoChroot("#{@information.mainDirectoryPath}/#{Default::PatchesDirectoryName}","#{workDirectoryPathNoChroot}/#{Default::PatchesDirectoryName}")
            end

            rescue exception
                ISM::Error.show(className: "ISM::Software #{information.colouredFullVersionName}",
                                functionName: "extract",
                                errorTitle: "Execution failure",
                                error: "Failed to execute the function",
                                exception: exception)
        end

        def extractSources
            extractArchive("#{workDirectoryPathNoChroot}/#{Default::SourcesArchiveName}", workDirectoryPathNoChroot)
            moveFileNoChroot("#{workDirectoryPathNoChroot}/#{@information.versionName}","#{workDirectoryPathNoChroot}/#{Default::SourcesDirectoryName}")

            rescue exception
                ISM::Error.show(className: "ISM::Software #{information.colouredFullVersionName}",
                                functionName: "extractSources",
                                errorTitle: "Execution failure",
                                error: "Failed to execute the function",
                                exception: exception)
        end

        def extractAdditions
            ISM::Core::Notification.extractAdditions

            @additions.each do |link|
                archiveName = link.lchop(link[0..link.rindex("/")])

                extractArchive("#{workDirectoryPathNoChroot}/#{archiveName}", workDirectoryPathNoChroot)
            end

            rescue exception
                ISM::Error.show(className: "ISM::Software #{information.colouredFullVersionName}",
                                functionName: "extractAdditions",
                                errorTitle: "Execution failure",
                                error: "Failed to execute the function",
                                exception: exception)
        end

        def extractArchive(archivePath : String, destinationPath = workDirectoryPathNoChroot)
            process = Process.run(  "tar -xf #{archivePath}",
                                    shell: true,
                                    chdir: destinationPath)

            if !process.success?
                ISM::Error.show(className: "ISM::Software #{information.colouredFullVersionName}",
                                functionName: "extractArchive",
                                errorTitle: "Execution failure",
                                error: "Failed to execute the function",
                                failedProcess: process)
            end
        end
        
        def patch
            ISM::Core::Notification.patch(@information)

            if Dir.exists?("#{"#{workDirectoryPathNoChroot}/#{Default::PatchesDirectoryName}"}")
                Dir["#{"#{workDirectoryPathNoChroot}/#{Default::PatchesDirectoryName}"}/*"].each do |patch|
                    applyPatch(patch)
                end
            end

            if Dir.exists?("#{Ism.settings.rootPath}#{ISM::Path::PatchesDirectory}/#{@information.versionName}")
                Dir["#{Ism.settings.rootPath}#{ISM::Path::PatchesDirectory}/#{@information.versionName}/*"].each do |patch|
                    patchName = patch.lchop(patch[0..patch.rindex("/")])
                    ISM::Core::Notification.localPatch(patchName)
                    applyPatch(patch)
                end
            end

            rescue exception
                ISM::Error.show(className: "ISM::Software #{information.colouredFullVersionName}",
                                functionName: "patch",
                                errorTitle: "Execution failure",
                                error: "Failed to execute the function",
                                exception: exception)
        end
        
        def applyPatch(patch : String)
            process = Process.run(  "patch -Np1 -i #{patch}",
                                    error: :inherit,
                                    shell: true,
                                    chdir: mainWorkDirectoryPathNoChroot)
            if !process.success?
                ISM::Error.show(className: "ISM::Software #{information.colouredFullVersionName}",
                                functionName: "applyPatch",
                                errorTitle: "Execution failure",
                                error: "Failed to execute the function",
                                failedProcess: process)
            end
        end

        def prepare
            ISM::Core::Notification.prepare(@information)

            #Generate all build directories
            @buildDirectoryNames.keys.each do |key|
                if !Dir.exists?(buildDirectoryPathNoChroot(key))
                    makeDirectoryNoChroot(buildDirectoryPathNoChroot(key))
                end
            end

            rescue exception
                ISM::Error.show(className: "ISM::Software #{information.colouredFullVersionName}",
                                functionName: "prepare",
                                errorTitle: "Execution failure",
                                error: "Failed to execute the function",
                                exception: exception)
        end

        #Special function to improve performance (Internal use only)
        def copyFileNoChroot(path : String, targetPath : String)
            FileUtils.cp(path, targetPath)

            rescue exception
                ISM::Error.show(className: "ISM::Software #{information.colouredFullVersionName}",
                                functionName: "copyFileNoChroot",
                                errorTitle: "Execution failure",
                                error: "Failed to execute the function",
                                exception: exception)
        end

        #Special function to improve performance (Internal use only)
        def copyDirectoryNoChroot(path : String, targetPath : String)
            FileUtils.cp_r(path, targetPath)

            rescue exception
                ISM::Error.show(className: "ISM::Software #{information.colouredFullVersionName}",
                                functionName: "copyDirectoryNoChroot",
                                errorTitle: "Execution failure",
                                error: "Failed to execute the function",
                                exception: exception)
        end

        #Special function to improve performance (Internal use only)
        def deleteFileNoChroot(path : String)
            FileUtils.rm(path)

            rescue exception
                ISM::Error.show(className: "ISM::Software #{information.colouredFullVersionName}",
                                functionName: "deleteFileNoChroot",
                                errorTitle: "Execution failure",
                                error: "Failed to execute the function",
                                exception: exception)
        end

        #Special function to improve performance (Internal use only)
        def moveFileNoChroot(path : String, newPath : String)
            FileUtils.mv(path, newPath)

            rescue exception
                ISM::Error.show(className: "ISM::Software #{information.colouredFullVersionName}",
                                functionName: "moveFileNoChroot",
                                errorTitle: "Execution failure",
                                error: "Failed to execute the function",
                                exception: exception)
        end

        #Special function to improve performance (Internal use only)
        def makeDirectoryNoChroot(path : String)
            FileUtils.mkdir_p(path)

            rescue exception
                ISM::Error.show(className: "ISM::Software #{information.colouredFullVersionName}",
                                functionName: "makeDirectoryNoChroot",
                                errorTitle: "Execution failure",
                                error: "Failed to execute the function",
                                exception: exception)
        end

        #Special function to improve performance (Internal use only)
        def deleteDirectoryNoChroot(path : String)
            FileUtils.rm_r(path)

            rescue exception
                ISM::Error.show(className: "ISM::Software #{information.colouredFullVersionName}",
                                functionName: "deleteDirectoryNoChroot",
                                errorTitle: "Execution failure",
                                error: "Failed to execute the function",
                                exception: exception)
        end

        def fileUpdateContent(path : String, data : String)
            requestedCommands = <<-CMD
            grep -q '#{data}' '#{path}' || echo "#{data}" >> '#{path}'
            CMD

            process = Ism.runSystemCommand(command: requestedCommands, installerOutput: true)

            rescue exception
                ISM::Error.show(className: "ISM::Software #{information.colouredFullVersionName}",
                                functionName: "fileUpdateContent",
                                errorTitle: "Execution failure",
                                error: "Failed to execute the function",
                                exception: exception)
        end

        def fileReplaceText(path : String, text : String, newText : String)
            requestedCommands = <<-CMD
            sed -i 's/#{text.gsub(/([\.\/])/, %q(\\\1))}/#{newText.gsub(/([\.\/])/, %q(\\\1))}/g' #{path}
            CMD

            process = Ism.runSystemCommand(command: requestedCommands, installerOutput: true)

            rescue exception
                ISM::Error.show(className: "ISM::Software #{information.colouredFullVersionName}",
                                functionName: "fileReplaceText",
                                errorTitle: "Execution failure",
                                error: "Failed to execute the function",
                                exception: exception)
        end

        def fileReplaceLineContaining(path : String, text : String, newLine : String)
            requestedCommands = <<-CMD
            sed -i '/#{text.gsub(/([\.\/])/, %q(\\\1))}/c\#{newText.gsub(/([\.\/])/, %q(\\\1))}' #{path}
            CMD

            process = Ism.runSystemCommand(command: requestedCommands, installerOutput: true)

            rescue exception
                ISM::Error.show(className: "ISM::Software #{information.colouredFullVersionName}",
                                functionName: "fileReplaceLineContaining",
                                errorTitle: "Execution failure",
                                error: "Failed to execute the function",
                                exception: exception)
        end

        def fileReplaceTextAtLineNumber(path : String, text : String, newText : String,lineNumber : UInt64)
            requestedCommands = <<-CMD
            sed -i '#{lineNumber.to_s}s/#{text.gsub(/([\.\/])/, %q(\\\1))}/#{newText.gsub(/([\.\/])/, %q(\\\1))}/' #{path}
            CMD

            process = Ism.runSystemCommand(command: requestedCommands, installerOutput: true)

            rescue exception
                ISM::Error.show(className: "ISM::Software #{information.colouredFullVersionName}",
                                functionName: "fileReplaceTextAtLineNumber",
                                errorTitle: "Execution failure",
                                error: "Failed to execute the function",
                                exception: exception)
        end

        def fileDeleteLine(path : String, lineNumber : UInt64)
            requestedCommands = <<-CMD
            sed -i '#{lineNumber.to_s}d' #{path}
            CMD

            process = Ism.runSystemCommand(command: requestedCommands, installerOutput: true)

            rescue exception
                ISM::Error.show(className: "ISM::Software #{information.colouredFullVersionName}",
                                functionName: "fileDeleteLine",
                                errorTitle: "Execution failure",
                                error: "Failed to execute the function",
                                exception: exception)
        end

        def fileWriteData(path : String, data : String)
            requestedCommands = <<-CMD
            cat > #{path} <<"EOF"
            #{data}
            EOF
            CMD

            process = Ism.runSystemCommand(command: requestedCommands, installerOutput: true)

            rescue exception
                ISM::Error.show(className: "ISM::Software #{information.colouredFullVersionName}",
                                functionName: "fileWriteData",
                                errorTitle: "Execution failure",
                                error: "Failed to execute the function",
                                exception: exception)
        end

        def fileAppendData(path : String, data : String)
            requestedCommands = <<-CMD
            echo "#{data}" > "#{path}"
            CMD

            process = Ism.runSystemCommand(command: requestedCommands, installerOutput: true)

            rescue exception
                ISM::Error.show(className: "ISM::Software #{information.colouredFullVersionName}",
                                functionName: "fileAppendData",
                                errorTitle: "Execution failure",
                                error: "Failed to execute the function",
                                exception: exception)
        end

        def fileAppendDataFromFile(path : String, fromPath : String)
            requestedCommands = <<-CMD
            cat "#{fromPath}" >> "#{path}"
            CMD

            process = Ism.runSystemCommand(command: requestedCommands, installerOutput: true)

            rescue exception
                ISM::Error.show(className: "ISM::Software #{information.colouredFullVersionName}",
                                functionName: "fileAppendDataFromFile",
                                errorTitle: "Execution failure",
                                error: "Failed to execute the function",
                                exception: exception)
        end

        def replaceTextAllFilesRecursivelyNamed(path : String, filename : String, text : String, newText : String)
            requestedCommands = <<-CMD
            find -name #{filename} -exec sed -i 's/#{text.gsub(/([\.\/])/, %q(\\\1))}/#{newText.gsub(/([\.\/])/, %q(\\\1))}/' {} \\;
            CMD

            process = Ism.runSystemCommand(command: requestedCommands, path: path, installerOutput: true)

            rescue exception
                ISM::Error.show(className: "ISM::Software #{information.colouredFullVersionName}",
                                functionName: "replaceTextAllFilesRecursivelyNamed",
                                errorTitle: "Execution failure",
                                error: "Failed to execute the function",
                                exception: exception)
        end

        def deleteAllFilesRecursivelyFinishing(path : String, extensions = Array(String).new)
            extensionCommands = String.build do |output|
                extensions.each do |extension|
                    output << "-name \\*." << extension << ' '
                end
            end

            requestedCommands = <<-CMD
                                find #{path} #{extensionCommands} -delete
                                CMD

            process = Ism.runSystemCommand(command: requestedCommands, installerOutput: true)

            rescue exception
                ISM::Error.show(className: "ISM::Software #{information.colouredFullVersionName}",
                                functionName: "deleteAllFilesRecursivelyFinishing",
                                errorTitle: "Execution failure",
                                error: "Failed to execute the function",
                                exception: exception)
        end

        def makeLink(target : String, path : String, type : Symbol)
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
                                functionName: "makeLink",
                                errorTitle: "Unknown link type",
                                error: "The requested link type does not exist")
            end

            requestedCommands = "#{command} '#{target}' #{path}"

            process = Ism.runSystemCommand(command: requestedCommands, installerOutput: true)

            if !process.success?
                ISM::Error.show(className: "ISM::Software #{information.colouredFullVersionName}",
                                functionName: "makeLink",
                                errorTitle: "Execution failure",
                                error: "Failed to execute the function",
                                failedProcess: process)
            end
        end

        def generateEmptyFile(path : String)
            requestedCommands = "touch #{path}"

            process = Ism.runSystemCommand(command: requestedCommands, installerOutput: true)

            if !process.success?
                ISM::Error.show(className: "ISM::Software #{information.colouredFullVersionName}",
                                functionName: "generateEmptyFile",
                                errorTitle: "Execution failure",
                                error: "Failed to execute the function",
                                failedProcess: process)
            end
        end

        def copyFile(path : String, targetPath : String)
            requestedCommands = "cp #{path} #{targetPath}"

            process = Ism.runSystemCommand(command: requestedCommands, installerOutput: true)

            if !process.success?
                ISM::Error.show(className: "ISM::Software #{information.colouredFullVersionName}",
                                functionName: "copyFile",
                                errorTitle: "Execution failure",
                                error: "Failed to execute the function",
                                failedProcess: process)
            end
        end

        def copyDirectory(path : String, targetPath : String)
            requestedCommands = "cp -r #{path} #{targetPath}"

            process = Ism.runSystemCommand(command: requestedCommands, installerOutput: true)

            if !process.success?
                ISM::Error.show(className: "ISM::Software #{information.colouredFullVersionName}",
                                functionName: "copyDirectory",
                                errorTitle: "Execution failure",
                                error: "Failed to execute the function",
                                failedProcess: process)
            end
        end

        def moveFile(path : String, newPath : String)
            requestedCommands = "mv #{path} #{newPath}"

            process = Ism.runSystemCommand(command: requestedCommands, installerOutput: true)

            if !process.success?
                ISM::Error.show(className: "ISM::Software #{information.colouredFullVersionName}",
                                functionName: "moveFile",
                                errorTitle: "Execution failure",
                                error: "Failed to execute the function",
                                failedProcess: process)
            end
        end

        def makeDirectory(path : String)
            requestedCommands = "mkdir -p #{path}"

            process = Ism.runSystemCommand(command: requestedCommands, installerOutput: true)

            if !process.success?
                ISM::Error.show(className: "ISM::Software #{information.colouredFullVersionName}",
                                functionName: "makeDirectory",
                                errorTitle: "Execution failure",
                                error: "Failed to execute the function",
                                failedProcess: process)
            end
        end

        def deleteDirectory(path : String)
            requestedCommands = "rm -r #{path}"

            process = Ism.runSystemCommand(command: requestedCommands, installerOutput: true)

            if !process.success?
                ISM::Error.show(className: "ISM::Software #{information.colouredFullVersionName}",
                                functionName: "deleteDirectory",
                                errorTitle: "Execution failure",
                                error: "Failed to execute the function",
                                failedProcess: process)
            end
        end

        def deleteFile(path : String)
            requestedCommands = "rm #{path}"

            process = Ism.runSystemCommand(command: requestedCommands, installerOutput: true)

            if !process.success?
                ISM::Error.show(className: "ISM::Software #{information.colouredFullVersionName}",
                                functionName: "deleteFile",
                                errorTitle: "Execution failure",
                                error: "Failed to execute the function",
                                failedProcess: process)
            end
        end

        def runChmodCommand(arguments = String.new)
            requestedCommands = "chmod #{arguments}"

            process = Ism.runSystemCommand( command: requestedCommands,
                                            installerOutput: true,
                                            asRoot: true)

            if !process.success?
                ISM::Error.show(className: "ISM::Software #{information.colouredFullVersionName}",
                                functionName: "runChmodCommand",
                                errorTitle: "Execution failure",
                                error: "Failed to execute the function",
                                failedProcess: process)
            end
        end

        def runChownCommand(arguments = String.new)
            requestedCommands = "chown #{arguments}"

            process = Ism.runSystemCommand( command: requestedCommands,
                                            installerOutput: true,
                                            asRoot: true)

            if !process.success?
                ISM::Error.show(className: "ISM::Software #{information.colouredFullVersionName}",
                                functionName: "runChownCommand",
                                errorTitle: "Execution failure",
                                error: "Failed to execute the function",
                                failedProcess: process)
            end
        end

        def runUserAddCommand(arguments : String)
            requestedCommands = "useradd -R #{Ism.settings.rootPath} #{arguments}"

            process = Ism.runSystemCommand( command: requestedCommands,
                                            installerOutput: true,
                                            asRoot: true,
                                            viaChroot: false)

            if !process.success? && process.exit_code != 9
                ISM::Error.show(className: "ISM::Software #{information.colouredFullVersionName}",
                                functionName: "runUserAddCommand",
                                errorTitle: "Execution failure",
                                error: "Failed to execute the function",
                                failedProcess: process)
            end
        end

        def runUserDelCommand(arguments : String)
            requestedCommands = "userdel -R #{Ism.settings.rootPath} #{arguments}"

            process = Ism.runSystemCommand( command: requestedCommands,
                                            installerOutput: true,
                                            asRoot: true,
                                            viaChroot: false)

            if !process.success? && process.exit_code != 9
                ISM::Error.show(className: "ISM::Software #{information.colouredFullVersionName}",
                                functionName: "runUserDelCommand",
                                errorTitle: "Execution failure",
                                error: "Failed to execute the function",
                                failedProcess: process)
            end
        end

        def runGroupAddCommand(arguments : String)
            requestedCommands = "groupadd -R #{Ism.settings.rootPath} #{arguments}"

            process = Ism.runSystemCommand( command: requestedCommands,
                                            installerOutput: true,
                                            asRoot: true,
                                            viaChroot: false)

            if !process.success? && process.exit_code != 9
                ISM::Error.show(className: "ISM::Software #{information.colouredFullVersionName}",
                                functionName: "runGroupAddCommand",
                                errorTitle: "Execution failure",
                                error: "Failed to execute the function",
                                failedProcess: process)
            end
        end

        def runGroupDelCommand(arguments : String)
            requestedCommands = "groupdel -R #{Ism.settings.rootPath} #{arguments}"

            process = Ism.runSystemCommand( command: requestedCommands,
                                            installerOutput: true,
                                            asRoot: true,
                                            viaChroot: false)

            if !process.success? && process.exit_code != 9
                ISM::Error.show(className: "ISM::Software #{information.colouredFullVersionName}",
                                functionName: "runGroupDelCommand",
                                errorTitle: "Execution failure",
                                error: "Failed to execute the function",
                                failedProcess: process)
            end
        end

        def runFile(file : String, arguments = String.new, path = String.new, environment = Hash(String, String).new, environmentFilePath = String.new)
            Ism.runFile(file: file, arguments: arguments, path: path, environment: environment, environmentFilePath: environmentFilePath, installerOutput: true)
        end

        def runTarCommand(arguments = String.new, path = String.new)
            requestedCommands = "tar #{arguments}"

            process = Ism.runSystemCommand(command: requestedCommands, path: path, installerOutput: true)

            if !process.success?
                ISM::Error.show(className: "ISM::Software #{information.colouredFullVersionName}",
                                functionName: "runTarCommand",
                                errorTitle: "Execution failure",
                                error: "Failed to execute the function",
                                failedProcess: process)
            end
        end

        def runPythonCommand(arguments = String.new, path = String.new, environment = Hash(String, String).new, environmentFilePath = String.new, version = String.new)
            python = ISM::PythonDependency.new(software: @information, versionSeries: version)
            executable = python.executable
            requestedCommands = ISM::Software::Default::PythonCommandFormat % {Process.quote(executable), arguments}

            process = Ism.runSystemCommand(command: requestedCommands, path: path, environment: environment, environmentFilePath: environmentFilePath, installerOutput: true)

            if !process.success?
                ISM::Error.show(className: "ISM::Software #{information.colouredFullVersionName}",
                                functionName: "runPythonCommand",
                                errorTitle: "Execution failure",
                                error: "Failed to execute the function",
                                failedProcess: process)
            end
        end

        def runPipCommand(arguments = String.new, path = String.new, environment = Hash(String, String).new, environmentFilePath = String.new, version = String.new)
            python = ISM::PythonDependency.new(software: @information, versionSeries: version)
            executable = python.executable
            requestedCommands = ISM::Software::Default::PythonPipCommandFormat % {Process.quote(executable), arguments}

            process = Ism.runSystemCommand(command: requestedCommands, path: path, environment: environment, environmentFilePath: environmentFilePath, installerOutput: true)

            if !process.success?
                ISM::Error.show(className: "ISM::Software #{information.colouredFullVersionName}",
                                functionName: "runPipCommand",
                                errorTitle: "Execution failure",
                                error: "Failed to execute the function",
                                failedProcess: process)
            end
        end

        def runCrystalCommand(arguments = String.new, path = String.new, environment = Hash(String, String).new, environmentFilePath = String.new)
            requestedCommands = "CRYSTAL_WORKERS=#{Ism.settings.makeOptions[2..-1]} crystal #{arguments}"

            process = Ism.runSystemCommand(command: requestedCommands, path: path, environment: environment, installerOutput: true)

            if !process.success?
                ISM::Error.show(className: "ISM::Software #{information.colouredFullVersionName}",
                                functionName: "runCrystalCommand",
                                errorTitle: "Execution failure",
                                error: "Failed to execute the function",
                                failedProcess: process)
            end
        end

        def runCmakeCommand(arguments = String.new, path = String.new, environment = Hash(String, String).new, environmentFilePath = String.new, makeOptions = String.new, buildOptions = String.new)

            if Ism.targetSystemInformation.handleChroot && Ism.settings.rootPath != "/"

                if !environment.has_key?("CFLAGS")
                    environment["CFLAGS"] = "#{buildOptions == "" ? Ism.settings.chrootBuildOptions : buildOptions}"
                end

                if !environment.has_key?("CXXFLAGS")
                    environment["CXXFLAGS"] = "#{buildOptions == "" ? Ism.settings.chrootBuildOptions : buildOptions}"
                end
            else

                if !environment.has_key?("CFLAGS")
                    environment["CFLAGS"] = "#{buildOptions == "" ? Ism.settings.buildOptions : buildOptions}"
                end

                if !environment.has_key?("CXXFLAGS")
                    environment["CXXFLAGS"] = "#{buildOptions == "" ? Ism.settings.buildOptions : buildOptions}"
                end
            end

            requestedCommands = "cmake #{arguments}"

            process = Ism.runSystemCommand(command: requestedCommands, path: path, environment: environment, environmentFilePath: environmentFilePath, installerOutput: true)

            if !process.success?
                ISM::Error.show(className: "ISM::Software #{information.colouredFullVersionName}",
                                functionName: "runCmakeCommand",
                                errorTitle: "Execution failure",
                                error: "Failed to execute the function",
                                failedProcess: process)
            end
        end

        def runQmakeCommand(arguments = String.new, path = String.new, environment = Hash(String, String).new, environmentFilePath = String.new)
            requestedCommands = "qmake #{arguments}"

            process = Ism.runSystemCommand(command: requestedCommands, path: path, environment: environment, environmentFilePath: environmentFilePath, installerOutput: true)

            if !process.success?
                ISM::Error.show(className: "ISM::Software #{information.colouredFullVersionName}",
                                functionName: "runQmakeCommand",
                                errorTitle: "Execution failure",
                                error: "Failed to execute the function",
                                failedProcess: process)
            end
        end

        def runMesonCommand(arguments = String.new, path = String.new, environment = Hash(String, String).new, environmentFilePath = String.new)
            requestedCommands = "meson #{arguments}"

            process = Ism.runSystemCommand(command: requestedCommands, path: path, environment: environment, environmentFilePath: environmentFilePath, installerOutput: true)

            if !process.success?
                ISM::Error.show(className: "ISM::Software #{information.colouredFullVersionName}",
                                functionName: "runMesonCommand",
                                errorTitle: "Execution failure",
                                error: "Failed to execute the function",
                                failedProcess: process)
            end
        end

        def runNinjaCommand(arguments = String.new, path = String.new, environment = Hash(String, String).new, environmentFilePath = String.new, makeOptions = String.new, buildOptions = String.new)

            if Ism.targetSystemInformation.handleChroot && Ism.settings.rootPath != "/"
                prefix =    "#{makeOptions == "" ? Ism.settings.chrootMakeOptions : makeOptions}"

                if !environment.has_key?("CFLAGS")
                    environment["CFLAGS"] = "#{buildOptions == "" ? Ism.settings.chrootBuildOptions : buildOptions}"
                end

                if !environment.has_key?("CXXFLAGS")
                    environment["CXXFLAGS"] = "#{buildOptions == "" ? Ism.settings.chrootBuildOptions : buildOptions}"
                end
            else
                prefix =    "#{makeOptions == "" ? Ism.settings.makeOptions : makeOptions} "

                if !environment.has_key?("CFLAGS")
                    environment["CFLAGS"] = "#{buildOptions == "" ? Ism.settings.buildOptions : buildOptions}"
                end

                if !environment.has_key?("CXXFLAGS")
                    environment["CXXFLAGS"] = "#{buildOptions == "" ? Ism.settings.buildOptions : buildOptions}"
                end
            end

            requestedCommands = "ninja #{prefix} #{arguments}"

            process = Ism.runSystemCommand(command: requestedCommands, path: path, environment: environment, environmentFilePath: environmentFilePath, installerOutput: true)

            if !process.success?
                ISM::Error.show(className: "ISM::Software #{information.colouredFullVersionName}",
                                functionName: "runNinjaCommand",
                                errorTitle: "Execution failure",
                                error: "Failed to execute the function",
                                failedProcess: process)
            end
        end

        def runPwconvCommand(arguments = String.new)
            requestedCommands = "pwconv #{arguments}"

            process = Ism.runSystemCommand( command: requestedCommands,
                                            installerOutput: true,
                                            asRoot: true)

            if !process.success?
                ISM::Error.show(className: "ISM::Software #{information.colouredFullVersionName}",
                                functionName: "runPwconvCommand",
                                errorTitle: "Execution failure",
                                error: "Failed to execute the function",
                                failedProcess: process)
            end
        end

        def runGrpconvCommand(arguments = String.new)
            requestedCommands = "grpconv #{arguments}"

            process = Ism.runSystemCommand( command: requestedCommands,
                                            installerOutput: true,
                                            asRoot: true)

            if !process.success?
                ISM::Error.show(className: "ISM::Software #{information.colouredFullVersionName}",
                                functionName: "runGrpconvCommand",
                                errorTitle: "Execution failure",
                                error: "Failed to execute the function",
                                failedProcess: process)
            end
        end

        def runUdevadmCommand(arguments : String)
            requestedCommands = "udevadm #{arguments}"

            process = Ism.runSystemCommand( command: requestedCommands,
                                            installerOutput: true,
                                            asRoot: true)

            if !process.success?
                ISM::Error.show(className: "ISM::Software #{information.colouredFullVersionName}",
                                functionName: "runUdevadmCommand",
                                errorTitle: "Execution failure",
                                error: "Failed to execute the function",
                                failedProcess: process)
            end
        end

        def runDbusUuidgenCommand(arguments = String.new)
            requestedCommands = "dbus-uuidgen #{arguments}"

            process = Ism.runSystemCommand( command: requestedCommands,
                                            installerOutput: true,
                                            asRoot: true)

            if !process.success?
                ISM::Error.show(className: "ISM::Software #{information.colouredFullVersionName}",
                                functionName: "runDbusUuidgenCommand",
                                errorTitle: "Execution failure",
                                error: "Failed to execute the function",
                                failedProcess: process)
            end
        end

        def runMakeinfoCommand(arguments : String, path = String.new)
            requestedCommands = "makeinfo #{arguments}"

            process = Ism.runSystemCommand(command: requestedCommands, path: path, installerOutput: true)

            if !process.success?
                ISM::Error.show(className: "ISM::Software #{information.colouredFullVersionName}",
                                functionName: "runMakeinfoCommand",
                                errorTitle: "Execution failure",
                                error: "Failed to execute the function",
                                failedProcess: process)
            end
        end

        def runInstallInfoCommand(arguments : String)
            requestedCommands = "install-info #{arguments}"

            process = Ism.runSystemCommand( command: requestedCommands,
                                            installerOutput: true,
                                            asRoot: true)

            if !process.success?
                ISM::Error.show(className: "ISM::Software #{information.colouredFullVersionName}",
                                functionName: "runInstallInfoCommand",
                                errorTitle: "Execution failure",
                                error: "Failed to execute the function",
                                failedProcess: process)
            end
        end

        def runAutoconfCommand(arguments = String.new, path = String.new, environment = Hash(String, String).new, environmentFilePath = String.new)
            requestedCommands = "autoconf #{arguments}"

            process = Ism.runSystemCommand(command: requestedCommands, path: path, environment: environment, environmentFilePath: environmentFilePath, installerOutput: true)

            if !process.success?
                ISM::Error.show(className: "ISM::Software #{information.colouredFullVersionName}",
                                functionName: "runAutoconfCommand",
                                errorTitle: "Execution failure",
                                error: "Failed to execute the function",
                                failedProcess: process)
            end
        end

        def runAutoreconfCommand(arguments = String.new, path = String.new, environment = Hash(String, String).new, environmentFilePath = String.new)
            requestedCommands = "autoreconf #{arguments}"

            process = Ism.runSystemCommand(command: requestedCommands, path: path, environment: environment, environmentFilePath: environmentFilePath, installerOutput: true)

            if !process.success?
                ISM::Error.show(className: "ISM::Software #{information.colouredFullVersionName}",
                                functionName: "runAutoreconfCommand",
                                errorTitle: "Execution failure",
                                error: "Failed to execute the function",
                                failedProcess: process)
            end
        end

        def runLocaledefCommand(arguments : String)
            requestedCommands = "localedef #{arguments}"

            process = Ism.runSystemCommand( command: requestedCommands,
                                            installerOutput: true,
                                            asRoot: true)

            if !process.success?
                ISM::Error.show(className: "ISM::Software #{information.colouredFullVersionName}",
                                functionName: "runLocaledefCommand",
                                errorTitle: "Execution failure",
                                error: "Failed to execute the function",
                                failedProcess: process)
            end
        end

        def runGunzipCommand(arguments : String, path = String.new)
            requestedCommands = "gunzip #{arguments}"

            process = Ism.runSystemCommand(command: requestedCommands, path: path, installerOutput: true)

            if !process.success?
                ISM::Error.show(className: "ISM::Software #{information.colouredFullVersionName}",
                                functionName: "runGunzipCommand",
                                errorTitle: "Execution failure",
                                error: "Failed to execute the function",
                                failedProcess: process)
            end
        end

        def runMakeCaCommand(arguments : String)
            requestedCommands = "make-ca #{arguments}"

            process = Ism.runSystemCommand( command: requestedCommands,
                                            installerOutput: true,
                                            asRoot: true)

            if !process.success?
                ISM::Error.show(className: "ISM::Software #{information.colouredFullVersionName}",
                                functionName: "runMakeCaCommand",
                                errorTitle: "Execution failure",
                                error: "Failed to execute the function",
                                failedProcess: process)
            end
        end

        def runInstallCatalogCommand(arguments : String)
            requestedCommands = "install-catalog #{arguments}"

            process = Ism.runSystemCommand( command: requestedCommands,
                                            installerOutput: true,
                                            asRoot: true)

            if !process.success?
                ISM::Error.show(className: "ISM::Software #{information.colouredFullVersionName}",
                                functionName: "runInstallCatalogCommand",
                                errorTitle: "Execution failure",
                                error: "Failed to execute the function",
                                failedProcess: process)
            end
        end

        def runXmlCatalogCommand(arguments : String)
            requestedCommands = "xmlcatalog #{arguments}"

            process = Ism.runSystemCommand( command: requestedCommands,
                                            installerOutput: true,
                                            asRoot: true)

            if !process.success?
                ISM::Error.show(className: "ISM::Software #{information.colouredFullVersionName}",
                                functionName: "runXmlCatalogCommand",
                                errorTitle: "Execution failure",
                                error: "Failed to execute the function",
                                failedProcess: process)
            end
        end

        def runGtkQueryImmodules2Command(arguments = String.new)
            requestedCommands = "gtk-query-immodules-2.0 #{arguments}"

            process = Ism.runSystemCommand( command: requestedCommands,
                                            installerOutput: true,
                                            asRoot: true)

            if !process.success?
                ISM::Error.show(className: "ISM::Software #{information.colouredFullVersionName}",
                                functionName: "runGtkQueryImmodules2Command",
                                errorTitle: "Execution failure",
                                error: "Failed to execute the function",
                                failedProcess: process)
            end
        end

        def runGtkQueryImmodules3Command(arguments = String.new)
            requestedCommands = "gtk-query-immodules-3.0 #{arguments}"

            process = Ism.runSystemCommand( command: requestedCommands,
                                            installerOutput: true,
                                            asRoot: true)

            if !process.success?
                ISM::Error.show(className: "ISM::Software #{information.colouredFullVersionName}",
                                functionName: "runGtkQueryImmodules3Command",
                                errorTitle: "Execution failure",
                                error: "Failed to execute the function",
                                failedProcess: process)
            end
        end

        def runGlibCompileSchemasCommand(arguments = String.new)
            requestedCommands = "glib-compile-schemas #{arguments}"

            process = Ism.runSystemCommand( command: requestedCommands,
                                            installerOutput: true,
                                            asRoot: true)

            if !process.success?
                ISM::Error.show(className: "ISM::Software #{information.colouredFullVersionName}",
                                functionName: "runGlibCompileSchemasCommand",
                                errorTitle: "Execution failure",
                                error: "Failed to execute the function",
                                failedProcess: process)
            end
        end

        def runGdkPixbufQueryLoadersCommand(arguments = String.new)
            requestedCommands = "gdk-pixbuf-query-loaders #{arguments}"

            process = Ism.runSystemCommand(command: requestedCommands, installerOutput: true)

            if !process.success?
                ISM::Error.show(className: "ISM::Software #{information.colouredFullVersionName}",
                                functionName: "runGdkPixbufQueryLoadersCommand",
                                errorTitle: "Execution failure",
                                error: "Failed to execute the function",
                                failedProcess: process)
            end
        end

        def runUpdateMimeDatabaseCommand(arguments = String.new)
            requestedCommands = "update-mime-database #{arguments}"

            process = Ism.runSystemCommand(command: requestedCommands, installerOutput: true)

            if !process.success?
                ISM::Error.show(className: "ISM::Software #{information.colouredFullVersionName}",
                                functionName: "runUpdateMimeDatabaseCommand",
                                errorTitle: "Execution failure",
                                error: "Failed to execute the function",
                                failedProcess: process)
            end
        end

        def runCargoCommand(arguments : String, path = String.new, environment = Hash(String, String).new)
            requestedCommands = "cargo #{arguments}"

            process = Ism.runSystemCommand(command: requestedCommands, path: path, environment: environment, installerOutput: true)

            if !process.success?
                ISM::Error.show(className: "ISM::Software #{information.colouredFullVersionName}",
                                functionName: "runCargoCommand",
                                errorTitle: "Execution failure",
                                error: "Failed to execute the function",
                                failedProcess: process)
            end
        end

        def runXargoCommand(arguments : String, path = String.new)
            requestedCommands = "xargo #{arguments}"

            process = Ism.runSystemCommand(command: requestedCommands, path: path, installerOutput: true)

            if !process.success?
                ISM::Error.show(className: "ISM::Software #{information.colouredFullVersionName}",
                                functionName: "runXargoCommand",
                                errorTitle: "Execution failure",
                                error: "Failed to execute the function",
                                failedProcess: process)
            end
        end

        def runGccCommand(arguments = String.new, path = String.new)
            requestedCommands = "gcc #{arguments}"

            process = Ism.runSystemCommand(command: requestedCommands, path: path, installerOutput: true)

            if !process.success?
                ISM::Error.show(className: "ISM::Software #{information.colouredFullVersionName}",
                                functionName: "runGccCommand",
                                errorTitle: "Execution failure",
                                error: "Failed to execute the function",
                                failedProcess: process)
            end
        end

        def runRcUpdateCommand(arguments = String.new)
            requestedCommands = "rc-update #{arguments}"

            process = Ism.runSystemCommand( command: requestedCommands,
                                            installerOutput: true,
                                            asRoot: true)

            if !process.success?
                ISM::Error.show(className: "ISM::Software #{information.colouredFullVersionName}",
                                functionName: "runRcUpdateCommand",
                                errorTitle: "Execution failure",
                                error: "Failed to execute the function",
                                failedProcess: process)
            end
        end

        def runAlsactlCommand(arguments = String.new)
            requestedCommands = "alsactl #{arguments}"

            process = Ism.runSystemCommand( command: requestedCommands,
                                            installerOutput: true,
                                            asRoot: true)

            if !process.success?
                ISM::Error.show(className: "ISM::Software #{information.colouredFullVersionName}",
                                functionName: "runAlsactlCommand",
                                errorTitle: "Execution failure",
                                error: "Failed to execute the function",
                                failedProcess: process)
            end
        end

        def runGtkUpdateIconCacheCommand(arguments = String.new)
            requestedCommands = "gtk-update-icon-cache #{arguments}"

            process = Ism.runSystemCommand( command: requestedCommands,
                                            installerOutput: true,
                                            asRoot: true)

            if !process.success?
                ISM::Error.show(className: "ISM::Software #{information.colouredFullVersionName}",
                                functionName: "runGtkUpdateIconCacheCommand",
                                errorTitle: "Execution failure",
                                error: "Failed to execute the function",
                                failedProcess: process)
            end
        end

        def runUpdateDesktopDatabaseCommand(arguments = String.new)
            requestedCommands = "update-desktop-database #{arguments}"

            process = Ism.runSystemCommand( command: requestedCommands,
                                            installerOutput: true,
                                            asRoot: true)

            if !process.success?
                ISM::Error.show(className: "ISM::Software #{information.colouredFullVersionName}",
                                functionName: "runUpdateDesktopDatabaseCommand",
                                errorTitle: "Execution failure",
                                error: "Failed to execute the function",
                                failedProcess: process)
            end
        end

        def runZicCommand(arguments : String, path = String.new)
            requestedCommands = "zic #{arguments}"

            process = Ism.runSystemCommand( command: requestedCommands,
                                            installerOutput: true,
                                            asRoot: true,
                                            path: path)

            if !process.success?
                ISM::Error.show(className: "ISM::Software #{information.colouredFullVersionName}",
                                functionName: "runZicCommand",
                                errorTitle: "Execution failure",
                                error: "Failed to execute the function",
                                failedProcess: process)
            end
        end

        def prepareOpenrcServiceInstallation(path : String, name : String)
            servicesPath = "/etc/init.d/"

            makeDirectory("#{builtSoftwareDirectoryPath}#{Ism.settings.rootPath}#{servicesPath}")
            moveFile(path,"#{builtSoftwareDirectoryPath}#{Ism.settings.rootPath}#{servicesPath}#{name}")
            runChmodCommand("+x #{builtSoftwareDirectoryPath}#{Ism.settings.rootPath}#{servicesPath}#{name}")

            rescue exception
                ISM::Error.show(className: "ISM::Software #{information.colouredFullVersionName}",
                                functionName: "prepareOpenrcServiceInstallation",
                                errorTitle: "Execution failure",
                                error: "Failed to execute the function",
                                exception: exception)
        end

        def configure
            ISM::Core::Notification.configure(@information)
        end

        def configureSource(arguments = String.new, path = String.new, configureDirectory = String.new, environment = Hash(String, String).new, environmentFilePath = String.new, relatedToMainBuild = true)
            configureCommand = "#{@buildDirectory && relatedToMainBuild ? ".." : "."}/#{configureDirectory}/configure"

            requestedCommands = "#{configureCommand} #{arguments}"

            process = Ism.runSystemCommand(command: requestedCommands, path: path, environment: environment, environmentFilePath: environmentFilePath, installerOutput: true)

            if !process.success?
                ISM::Error.show(className: "ISM::Software #{information.colouredFullVersionName}",
                                functionName: "configureSource",
                                errorTitle: "Execution failure",
                                error: "Failed to execute the function",
                                failedProcess: process)
            end
        end
        
        def build
            ISM::Core::Notification.build(@information)
        end

        def makePerlSource(path = String.new)
            requestedCommands = "perl Makefile.PL"

            process = Ism.runSystemCommand(command: requestedCommands, path: path, installerOutput: true)

            if !process.success?
                ISM::Error.show(className: "ISM::Software #{information.colouredFullVersionName}",
                                functionName: "makePerlSource",
                                errorTitle: "Execution failure",
                                error: "Failed to execute the function",
                                failedProcess: process)
            end
        end

        def runCpanCommand(arguments = String.new)
            requestedCommands = "cpan #{arguments}"

            process = Ism.runSystemCommand( command: requestedCommands,
                                            installerOutput: true,
                                            asRoot: true)

            if !process.success?
                ISM::Error.show(className: "ISM::Software #{information.colouredFullVersionName}",
                                functionName: "runCpanCommand",
                                errorTitle: "Execution failure",
                                error: "Failed to execute the function",
                                failedProcess: process)
            end
        end

        def runDircolorsCommand(arguments = String.new)
            requestedCommands = "dircolors #{arguments}"

            process = Ism.runSystemCommand( command: requestedCommands,
                                            installerOutput: true,
                                            asRoot: true)

            if !process.success?
                ISM::Error.show(className: "ISM::Software #{information.colouredFullVersionName}",
                                functionName: "runDircolorsCommand",
                                errorTitle: "Execution failure",
                                error: "Failed to execute the function",
                                failedProcess: process)
            end
        end

        def runDepmodCommand(arguments = String.new)
            requestedCommands = "depmod #{arguments}"

            process = Ism.runSystemCommand( command: requestedCommands,
                                            installerOutput: true,
                                            asRoot: true)

            if !process.success?
                ISM::Error.show(className: "ISM::Software #{information.colouredFullVersionName}",
                                functionName: "runDepmodCommand",
                                errorTitle: "Execution failure",
                                error: "Failed to execute the function",
                                failedProcess: process)
            end
        end

        def runSshKeygenCommand(arguments = String.new)
            requestedCommands = "ssh-keygen #{arguments}"

            process = Ism.runSystemCommand(command: requestedCommands, installerOutput: true)

            if !process.success?
                ISM::Error.show(className: "ISM::Software #{information.colouredFullVersionName}",
                                functionName: "runSshKeygenCommand",
                                errorTitle: "Execution failure",
                                error: "Failed to execute the function",
                                failedProcess: process)
            end
        end

        def makeSource(arguments = String.new, path = String.new, environment = Hash(String, String).new, environmentFilePath = String.new, makeOptions = String.new, buildOptions = String.new)

            if Ism.targetSystemInformation.handleChroot && Ism.settings.rootPath != "/"
                prefix = "#{makeOptions == "" ? Ism.settings.chrootMakeOptions : makeOptions}"

                if !environment.has_key?("CFLAGS")
                    environment["CFLAGS"] = "#{buildOptions == "" ? Ism.settings.chrootBuildOptions : buildOptions}"
                end

                if !environment.has_key?("CXXFLAGS")
                    environment["CXXFLAGS"] = "#{buildOptions == "" ? Ism.settings.chrootBuildOptions : buildOptions}"
                end
            else
                prefix =    "#{makeOptions == "" ? Ism.settings.makeOptions : makeOptions} "

                if !environment.has_key?("CFLAGS")
                    environment["CFLAGS"] = "#{buildOptions == "" ? Ism.settings.buildOptions : buildOptions}"
                end

                if !environment.has_key?("CXXFLAGS")
                    environment["CXXFLAGS"] = "#{buildOptions == "" ? Ism.settings.buildOptions : buildOptions}"
                end
            end

            requestedCommands = "make #{prefix} #{arguments}"

            process = Ism.runSystemCommand(command: requestedCommands, path: path, environment: environment, environmentFilePath: environmentFilePath, installerOutput: true)

            if !process.success?
                ISM::Error.show(className: "ISM::Software #{information.colouredFullVersionName}",
                                functionName: "makeSource",
                                errorTitle: "Execution failure",
                                error: "Failed to execute the function",
                                failedProcess: process)
            end
        end

        def prepareInstallation
            ISM::Core::Notification.prepareInstallation(@information)
        end

        def recordInstallationInformation : Tuple(UInt128, UInt128, UInt128, UInt128)
            directoryNumber = UInt128.new(0)
            symlinkNumber = UInt128.new(0)
            fileNumber = UInt128.new(0)
            totalSize = UInt128.new(0)

            filesList = Dir.glob(["#{builtSoftwareDirectoryPathNoChroot}/**/*"], match: :dot_files)

            directoryNumber = UInt128.new(0)
            symlinkNumber = UInt128.new(0)
            fileNumber = UInt128.new(0)
            totalSize = UInt128.new(0)

            filesList.each do |entry|

                finalDestination = "/#{entry.sub(builtSoftwareDirectoryPathNoChroot,"")}"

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
                ISM::Error.show(className: "ISM::Software #{information.colouredFullVersionName}",
                                functionName: "recordInstallationInformation",
                                errorTitle: "Execution failure",
                                error: "Failed to execute the function",
                                exception: exception)
        end

        def updateSystemCache
            ISM::Core::Notification.updateSystemCache

            Ism.refreshLibraryCache
        end

        def deploy
            ISM::Core::Notification.deploy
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
        end

        private def installStagedSymlink(source : String, destination : String, privileged : Bool)
            File.chown(source, 0, 0, follow_symlinks: false) if privileged
            File.rename(source, destination)

            rescue exception : File::Error
            raise exception unless exception.os_error == Errno::EXDEV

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
        def stripFileListNoChroot(fileList : Array(String))
            requestedCommands = Array(String).new

            fileList.each do |file|
                quotedPath = "'#{file.gsub("'", "'\\''")}'"
                requestedCommands.push("strip --strip-unneeded -- #{quotedPath} > /dev/null 2>&1")
            end

            process = Ism.runSystemCommand( command: requestedCommands,
                                            asRoot: true,
                                            viaChroot: false)

            #No exit process because if the file can't be strip, we can just keep going
            rescue
        end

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
        end

        private def stageDefaultSymlinks(stagedRoot : String)
            return if @defaultSymlinks.empty?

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
        end

        # Allows the installer to take ownership of a staged symlink from an older release.
        def allowInstalledSymlinkReplacement(path : String)
            if !path.starts_with?(File::SEPARATOR) || path != File.expand_path(path) || path == File::SEPARATOR_STRING
                raise ArgumentError.new(ISM::Software::Default::InvalidInstalledSymlinkPathText % {path.inspect})
            end

            @replaceableInstalledSymlinks.add(path)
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
        end

        def install(preserveLibtoolArchives = false, stripFiles = true)
            ISM::Core::Notification.install(@information)

            handleChroot = Ism.targetSystemInformation.handleChroot
            condition = handleChroot || Ism.settings.rootPath == "/"

            if handleChroot
                ISM::Core::Security.unlockSystemAccess(commandLine: Ism)
            end

            targetRoot = File.realpath(Ism.settings.rootPath)
            stagedRoot = File.expand_path("#{builtSoftwareDirectoryPathNoChroot}/#{Ism.settings.rootPath}").rstrip('/')
            stageDefaultSymlinks(stagedRoot: stagedRoot)
            fileList = Dir.glob(["#{stagedRoot}/**/*"], match: :dot_files).sort
            replaced = Ism.replacedVersion(software: @information)
            previousFiles = previousInstalledFiles(replaced: replaced)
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

            if stripFiles
                ISM::Core::Notification.stripFiles
                stripFileListNoChroot(fileList.select { |entry| File.info(entry, follow_symlinks: false).file? })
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

                sharedPaths = checkOtherVersionPaths(fileList: fileList, ownedPaths: otherVersionsFiles,
                                                    stagedRoot: stagedRoot, targetRoot: targetRoot,
                                                    preserveLibtoolArchives: preserveLibtoolArchives)

                fileList.each do |entry|
                    next unless installableStagedEntry?(entry: entry, preserveLibtoolArchives: preserveLibtoolArchives)
                    finalDestination, recordedFilePath = stagedInstallationPath(entry, stagedRoot, targetRoot)

                    if preserveConfiguration(path: recordedFilePath, destination: finalDestination, previous: previousFiles[recordedFilePath]?)
                        installedPaths[recordedFilePath] = finalDestination
                        stagedConfiguration = Software::Information::InstalledFile.capture(path: recordedFilePath, installedPath: entry)
                        preservedConfigurations[recordedFilePath] = stagedConfiguration.try { |file| file.checksum }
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

                    finalDestination = securityMetadata.checkedPath(finalDestination) if securityMetadata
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

            deploy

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
            end

            if Ism.softwareIsRequestedSoftware(@information)
                Ism.addSoftwareToFavouriteGroup(@information.fullVersionName)
            end

            if Ism.removeObsoleteInstalledPaths(software: @information, installedFiles: installedFiles, privileged: condition)
                updateSystemCache
            end

            Ism.addInstalledSoftware(softwareInformation: @information,
                                     installedFiles: installedFiles,
                                     transferredSymlinks: @replaceableInstalledSymlinks)

            if Ism.targetSystemInformation.handleChroot
                ISM::Core::Security.lockSystemAccess(commandLine: Ism)
            end

            rescue exception
                ISM::Error.show(className: "ISM::Software #{information.colouredFullVersionName}",
                                functionName: "install",
                                errorTitle: "Execution failure",
                                error: "Failed to execute the function",
                                exception: exception)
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
        end

        # Keep edited configuration files and legacy files whose original checksum is unknown.
        # Example: a local /etc/example.conf edit survives both an upgrade and a reinstall.
        private def preserveConfiguration(path : String, destination : String, previous : Software::Information::InstalledFile?) : Bool
            if !previous || !path.starts_with?("/etc/")
                return false
            end

            current = Software::Information::InstalledFile.capture(path: path, installedPath: destination)
            if !current || !current.checksum
                return false
            end

            return current.checksum != (previous.distributedChecksum || previous.checksum)
        end

        # Maps a staged entry to its destination and recorded path below the target root.
        private def stagedInstallationPath(entry : String, stagedRoot : String, targetRoot : String) : Tuple(String, String)
            recorded = entry.lchop(stagedRoot)
            return {File.join(targetRoot, recorded.lchop('/')), recorded}
        end

        # Retains the existing libtool archive policy for preflight and installation.
        private def installableStagedEntry?(entry : String, preserveLibtoolArchives : Bool) : Bool
            return File.directory?(entry) || !entry.ends_with?(".la") || preserveLibtoolArchives
        end

        # Allows unchanged shared files and directories without rewriting another version's files.
        # Checks every shared path before the installation starts moving staged entries.
        private def checkOtherVersionPaths(fileList : Array(String), ownedPaths : Set(String), stagedRoot : String, targetRoot : String, preserveLibtoolArchives : Bool) : Set(String)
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
                    raise IO::Error.new(Default::OtherVersionFileConflict % {@information.fullVersionName, recorded})
                end

                shared.add(recorded)
            end

            return shared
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
                                       previous: previousFiles, retained: retained)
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
        end

        def kernelSourcesArchitecturePath : String
            return "#{kernelSourcesPath}arch/"
        end

        def kernelKconfigFilePath : String
            return "#{kernelSourcesPath}Kconfig"
        end

        def kernelArchitectureKconfigFilePath : String
            return "#{kernelSourcesArchitecturePath}Kconfig"
        end

        def kernelConfigFilePath : String
            return "#{kernelSourcesPath}.config"
        end

        def kernelOptionsDatabasePath : String
            return "#{Ism.settings.rootPath}#{ISM::Path::KernelOptionsDirectory}#{mainKernelName}"
        end

        # Refreshes the option database using the same source reader as the solver.
        # Example: USB_CAMERA records its full USB && (PCI || OF) expression.
        def updateKernelOptionsDatabase
            ISM::Core::Notification.updateKernelOptionsDatabase(Ism.selectedKernel)
            catalog = ISM::KernelOptionCatalog.new(root: kernelSourcesPath, architecture: Ism.kernelConfigurationArchitecture)

            makeDirectoryNoChroot(kernelOptionsDatabasePath)

            catalog.definitions.each_key do |name|
                option = ISM::KernelOption.new(name: name,
                                               description: catalog.description(name: name),
                                               tristate: catalog.modular?(name: name),
                                               dependencyExpression: catalog.promptConditions(name: name) || "")
                option.writeConfiguration("#{kernelOptionsDatabasePath}/#{name}.inf")
            end

            rescue exception
                ISM::Error.show(className: "ISM::Software #{information.colouredFullVersionName}",
                                functionName: "updateKernelOptionsDatabase",
                                errorTitle: "Execution failure",
                                error: "Failed to execute the function",
                                exception: exception)
        end

        def recordNeededKernelOptions
            ISM::Core::Notification.recordNeededKernelOptions
        end
        
        # The final SystemBase deploy requests removal. Pass1 and Pass2 leave the tools available.
        protected def cleanCrossToolchain
            if @removeCrossToolchain
                Core::Notification.runningSubProcess(Core::Notification::Default::RemoveCrossToolchainText)
                Ism.removeCrossToolchain
                @removeCrossToolchain = false
            end
        end

        def clean
            ISM::Core::Notification.clean(@information)
            cleanCrossToolchain

            cleanWorkDirectoryPath
        end

        def cleanWorkDirectoryPath
            Core::Security.runAsSuperUser {
                if Dir.exists?(workDirectoryPathNoChroot)
                    deleteDirectoryNoChroot(workDirectoryPathNoChroot)
                end
            }

            makeDirectoryNoChroot(workDirectoryPathNoChroot)

            rescue exception
                ISM::Error.show(className: "ISM::Software #{information.colouredFullVersionName}",
                                functionName: "cleanWorkDirectoryPath",
                                errorTitle: "Execution failure",
                                error: "Failed to execute the function",
                                exception: exception)
        end

        def showInformations
            puts
            ISM::Core::Notification.informationsTitle(@information.name,@information.version)
        end

        def option(optionName : String) : Bool
            return @information.option(optionName)
        end

        def dependency(fullName : String) : Software::Information
            @information.dependencies(unsorted: true).each do |entry|
                if entry.fullName == fullName
                    return entry.information
                end
            end

            return Software::Information.new

            rescue exception
                ISM::Error.show(className: "ISM::Software #{information.colouredFullVersionName}",
                                functionName: "dependency",
                                errorTitle: "Execution failure",
                                error: "Failed to execute the function",
                                exception: exception)
        end

        def isGreatestVersion : Bool
            return Ism.softwareIsGreatestVersion(@information)
        end

        def majorVersion : Int32
            return SemanticVersion.parse(@information.version).major
        end

        def minorVersion : Int32
            return SemanticVersion.parse(@information.version).minor
        end

        def patchVersion : Int32
            return SemanticVersion.parse(@information.version).patch
        end

        #Internal use only
        def dependencyVersion(fullName : String) : SemanticVersion
            return SemanticVersion.parse(dependency(fullName).version)
        end

        #Internal use only
        def dependencyMajorVersion(fullName : String) : Int32
            return SemanticVersion.parse(dependency(fullName).version).major
        end

        #Internal use only
        def dependencyMinorVersion(fullName : String) : Int32
            return SemanticVersion.parse(dependency(fullName).version).minor
        end

        #Internal use only
        def dependencyPatchVersion(fullName : String) : Int32
            return SemanticVersion.parse(dependency(fullName).version).patch
        end

        def softwareVersion(fullName : String) : SemanticVersion
            if @information.dependencies(unsorted: true).any? { |entry| entry.fullName == fullName}
                return dependencyVersion(fullName)
            else
                return SemanticVersion.parse(Ism.getSoftwareInformation(fullName).version)
            end

            rescue exception
                ISM::Error.show(className: "ISM::Software #{information.colouredFullVersionName}",
                                functionName: "softwareVersion",
                                errorTitle: "Execution failure",
                                error: "Failed to execute the function",
                                exception: exception)
        end

        def softwareMajorVersion(fullName : String) : Int32
            if @information.dependencies(unsorted: true).any? { |entry| entry.fullName == fullName}
                return dependencyMajorVersion(fullName)
            else
                return SemanticVersion.parse(Ism.getSoftwareInformation(fullName).version).major
            end

            rescue exception
                ISM::Error.show(className: "ISM::Software #{information.colouredFullVersionName}",
                                functionName: "softwareMajorVersion",
                                errorTitle: "Execution failure",
                                error: "Failed to execute the function",
                                exception: exception)
        end

        def softwareMinorVersion(fullName : String) : Int32
            if @information.dependencies(unsorted: true).any? { |entry| entry.fullName == fullName}
                return dependencyMinorVersion(fullName)
            else
                return SemanticVersion.parse(Ism.getSoftwareInformation(fullName).version).minor
            end

            rescue exception
                ISM::Error.show(className: "ISM::Software #{information.colouredFullVersionName}",
                                functionName: "softwareMinorVersion",
                                errorTitle: "Execution failure",
                                error: "Failed to execute the function",
                                exception: exception)
        end

        def softwarePatchVersion(fullName : String) : Int32
            if @information.dependencies(unsorted: true).any? { |entry| entry.fullName == fullName}
                return dependencyPatchVersion(fullName)
            else
                return SemanticVersion.parse(Ism.getSoftwareInformation(fullName).version).patch
            end

            rescue exception
                ISM::Error.show(className: "ISM::Software #{information.colouredFullVersionName}",
                                functionName: "softwarePatchVersion",
                                errorTitle: "Execution failure",
                                error: "Failed to execute the function",
                                exception: exception)
        end

        def softwareIsInstalled(softwareName : String) : Bool
            return Ism.softwareAnyVersionInstalled(softwareName)
        end

        def architecture(architecture : String) : Bool
            return Ism.settings.systemTargetArchitecture == architecture
        end

        def kernelSelected : Bool
            return selectedKernel.isValid
        end

        def isCurrentKernel : Bool
            return selectedKernel.versionName == @information.versionName
        end

        def showInfo(message : String)
            ISM::Core::Notification.information(message)
        end

        def showInfoCode(message : String)
            ISM::Core::Notification.informationCode(message)
        end

        def component(name : String) : Software::Information
            return Ism.getSoftwareInformation(  userEntry: name,
                                                allowSearchByNameOnly: true,
                                                searchComponentsOnly: true)
        end

    end

end
